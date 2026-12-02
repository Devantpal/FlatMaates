// Supabase Edge Function: send-statement-email
// Phase 5.4: Secure Email Delivery Foundation for FINALIZED monthly statements.
//
// Security invariants:
// - Requires valid authenticated Supabase user JWT (no anonymous access).
// - Never trusts client-supplied financial totals, flat_id, member_id, or status.
// - Restricts recipient to the authenticated user's verified account email via
//   PostgreSQL RPC `create_statement_email_delivery_attempt`.
// - Keeps RESEND_API_KEY and RESEND_FROM_EMAIL strictly server-side.

import { createClient } from 'jsr:@supabase/supabase-js@2';
import { PDFDocument, StandardFonts, rgb } from 'npm:pdf-lib@1.17.1';
import { encodeBase64 } from 'jsr:@std/encoding@1/base64';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const MONTHS_SHORT = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const MONTHS_FULL = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, 'Content-Type': 'application/json' },
  });
}

function formatInrRs(paise: number): string {
  const isNeg = paise < 0;
  const abs = Math.abs(Math.trunc(paise));
  const rupees = Math.floor(abs / 100);
  const rem = String(abs % 100).padStart(2, '0');
  const digits = String(rupees);
  let grouped = digits;
  if (digits.length > 3) {
    const last3 = digits.slice(-3);
    const prefix = digits.slice(0, -3);
    let out = '';
    for (let i = 0; i < prefix.length; i++) {
      const remaining = prefix.length - i;
      out += prefix[i];
      if (remaining > 1 && remaining % 2 === 1) out += ',';
    }
    grouped = `${out},${last3}`;
  }
  return `${isNeg ? '-' : ''}Rs. ${grouped}.${rem}`;
}

function formatPeriodRange(startIso: string, endIso: string): string {
  const s = new Date(startIso);
  const e = new Date(new Date(endIso).getTime() - 1000);
  const fmt = (d: Date) =>
    `${String(d.getUTCDate()).padStart(2, '0')} ${MONTHS_FULL[d.getUTCMonth()]} ${d.getUTCFullYear()}`;
  return `${fmt(s)} - ${fmt(e)}`;
}

function formatPeriodShort(startIso: string, endIso: string): string {
  const s = new Date(startIso);
  const e = new Date(new Date(endIso).getTime() - 1000);
  const fmt = (d: Date) =>
    `${String(d.getUTCDate()).padStart(2, '0')} ${MONTHS_SHORT[d.getUTCMonth()]} ${d.getUTCFullYear()}`;
  return `${fmt(s)} - ${fmt(e)}`;
}

function mapResendError(
  status: number,
  providerBody?: { name?: string; message?: string } | null,
): { code: string; message: string } {
  const providerMsg = (providerBody?.message ?? '').toLowerCase();
  if (status === 400 || status === 422) {
    return { code: 'INVALID_RECIPIENT', message: 'Email request rejected by provider.' };
  }
  if (status === 403 &&
      (providerMsg.includes('verify a domain') ||
       providerMsg.includes('testing emails') ||
       providerMsg.includes('not verified'))) {
    return {
      code: 'SENDER_NOT_VERIFIED',
      message: 'Email sender domain is not verified with the provider yet. Please try again later.',
    };
  }
  if (status === 401 || status === 403) {
    return {
      code: 'UNAUTHORIZED_PROVIDER',
      message: 'Email service authorization failed. Please try again later.',
    };
  }
  if (status === 429) {
    return { code: 'RATE_LIMITED', message: 'Email provider rate limit reached. Please retry later.' };
  }
  if (status === 408) {
    return { code: 'NETWORK_ERROR', message: 'Email provider request timed out.' };
  }
  if (status >= 500) {
    return { code: 'PROVIDER_ERROR', message: 'Email provider is temporarily unavailable.' };
  }
  return { code: 'UNKNOWN_ERROR', message: 'Unable to send statement email.' };
}

async function generateCanonicalPdfBytes(params: {
  statement: Record<string, unknown>;
  flatName: string;
  categories: Array<Record<string, unknown>>;
  members: Array<{ name: string; paid: number; share: number; outstanding: number }>;
}): Promise<Uint8Array> {
  const doc = await PDFDocument.create();
  const font = await doc.embedFont(StandardFonts.Helvetica);
  const bold = await doc.embedFont(StandardFonts.HelveticaBold);

  let page = doc.addPage([595.28, 841.89]); // A4
  let y = 795;

  const sanitizeWinAnsi = (value: string): string =>
    value
      .replace(/₹/g, 'Rs. ')
      .replace(/[^\x20-\x7E]/g, ' ')
      .replace(/\s+/g, ' ')
      .trim();

  const drawText = (
    text: string,
    x: number,
    size = 10,
    isBold = false,
    color = rgb(0.1, 0.1, 0.1),
  ) => {
    if (y < 70) {
      page = doc.addPage([595.28, 841.89]);
      y = 795;
    }
    const safe = sanitizeWinAnsi(text);
    page.drawText(safe || '-', { x, y, size, font: isBold ? bold : font, color });
  };

  const stmt = params.statement;
  const periodShort = formatPeriodShort(
    String(stmt.period_start_at),
    String(stmt.period_end_at),
  );

  drawText('FlatMaates', 40, 18, true);
  y -= 18;
  drawText('Monthly Financial Statement', 40, 13, false);
  drawText('FINALIZED', 485, 11, true, rgb(0.05, 0.45, 0.15));
  y -= 20;
  drawText(`Flat: ${params.flatName}`, 40, 11, true);
  y -= 14;
  drawText(`Period: ${periodShort} (${String(stmt.billing_month)})`, 40, 10, false);

  y -= 26;
  drawText('Financial Summary', 40, 12, true);
  y -= 16;
  const summaryRows: Array<[string, number]> = [
    ['Total Expenses', Number(stmt.total_expense_paise ?? 0)],
    ['Completed Settlements', Number(stmt.total_completed_settlement_paise ?? 0)],
    ['Pending Settlements', Number(stmt.total_pending_settlement_paise ?? 0)],
    ['Closing Outstanding', Number(stmt.closing_net_balance_paise ?? 0)],
  ];
  for (const [label, val] of summaryRows) {
    drawText(label, 40, 10, false);
    drawText(formatInrRs(val), 420, 10, true);
    y -= 14;
  }

  y -= 14;
  drawText('Category Breakdown', 40, 12, true);
  y -= 16;
  if (params.categories.length === 0) {
    drawText('No expenses recorded for this period.', 40, 10, false, rgb(0.4, 0.4, 0.4));
    y -= 14;
  } else {
    for (const c of params.categories) {
      drawText(`${String(c.category)} (${String(c.expense_count)})`, 40, 10, false);
      drawText(formatInrRs(Number(c.total_paise ?? 0)), 420, 10, false);
      y -= 14;
    }
  }

  y -= 14;
  drawText('Member Summary', 40, 12, true);
  y -= 16;
  if (params.members.length === 0) {
    drawText('No active member records in this statement.', 40, 10, false, rgb(0.4, 0.4, 0.4));
    y -= 14;
  } else {
    drawText('Member', 40, 9, true);
    drawText('Paid', 240, 9, true);
    drawText('Share', 340, 9, true);
    drawText('Outstanding', 440, 9, true);
    y -= 14;
    for (const m of params.members) {
      drawText(m.name.slice(0, 28), 40, 9, false);
      drawText(formatInrRs(m.paid), 240, 9, false);
      drawText(formatInrRs(m.share), 340, 9, false);
      drawText(formatInrRs(m.outstanding), 440, 9, false);
      y -= 13;
    }
  }

  y -= 20;
  drawText('Generated from FlatMaates', 40, 8, false, rgb(0.4, 0.4, 0.4));
  y -= 11;
  drawText(`Statement ID: ${String(stmt.id)}`, 40, 8, false, rgb(0.4, 0.4, 0.4));
  y -= 11;
  drawText(`Finalized: ${String(stmt.finalized_at ?? '')}`, 40, 8, false, rgb(0.4, 0.4, 0.4));

  return await doc.save();
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS_HEADERS });
  }
  if (req.method !== 'POST') {
    return jsonResponse({ error_code: 'METHOD_NOT_ALLOWED', message: 'Use POST.' }, 405);
  }

  const authHeader = req.headers.get('Authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return jsonResponse({ error_code: 'UNAUTHORIZED', message: 'Missing Authorization header.' }, 401);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY');
  if (!supabaseUrl || !supabaseAnonKey) {
    return jsonResponse({ error_code: 'SERVER_CONFIG_ERROR', message: 'Supabase environment not configured.' }, 500);
  }

  const supabase = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authHeader } },
  });

  const { data: userData, error: userError } = await supabase.auth.getUser();
  if (userError || !userData.user) {
    return jsonResponse({ error_code: 'UNAUTHORIZED', message: 'Invalid or expired session.' }, 401);
  }

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return jsonResponse({ error_code: 'INVALID_REQUEST', message: 'Invalid JSON payload.' }, 400);
  }

  const statementId = typeof body.statement_id === 'string' ? body.statement_id.trim() : '';
  const recipientEmail = typeof body.recipient_email === 'string' ? body.recipient_email.trim() : '';
  const idempotencyKey = typeof body.idempotency_key === 'string' ? body.idempotency_key.trim() : null;

  if (!statementId || !recipientEmail) {
    return jsonResponse(
      { error_code: 'INVALID_REQUEST', message: 'statement_id and recipient_email are required.' },
      400,
    );
  }

  // Load finalized statement via user-scoped RLS
  const { data: stmt, error: stmtErr } = await supabase
    .from('monthly_statements')
    .select('*')
    .eq('id', statementId)
    .maybeSingle();

  if (stmtErr || !stmt) {
    return jsonResponse({ error_code: 'NOT_FOUND', message: 'Finalized statement not found.' }, 404);
  }
  if (stmt.status !== 'FINALIZED') {
    return jsonResponse(
      { error_code: 'DRAFT_BLOCKED', message: 'Only FINALIZED statements can be emailed.' },
      403,
    );
  }

  const [yearStr, monthStr] = String(stmt.billing_month).split('-');
  const monthIdx = Math.max(0, Math.min(11, Number(monthStr) - 1));
  const monthYearLabel = `${MONTHS_FULL[monthIdx]} ${yearStr}`;
  const subject = `FlatMaates - ${monthYearLabel} Monthly Financial Statement`;

  // Create server-side PREPARED delivery attempt (enforces recipient, rate limit, idempotency)
  const { data: deliveryId, error: attemptErr } = await supabase.rpc(
    'create_statement_email_delivery_attempt',
    {
      p_statement_id: statementId,
      p_recipient: recipientEmail,
      p_subject: subject,
      p_idempotency_key: idempotencyKey,
    },
  );

  if (attemptErr || !deliveryId) {
    const msg = attemptErr?.message ?? 'Unable to initiate statement email.';
    const isRateLimited = msg.includes('EMAIL_RATE_LIMITED');
    const isDuplicate = msg.includes('EMAIL_DUPLICATE_REQUEST');
    const isRecipientBlocked = msg.includes('RECIPIENT_NOT_AUTHORIZED');
    const status = isRateLimited ? 429 : isDuplicate ? 409 : isRecipientBlocked ? 403 : 400;
    const code = isRateLimited
      ? 'EMAIL_RATE_LIMITED'
      : isDuplicate
      ? 'EMAIL_DUPLICATE_REQUEST'
      : isRecipientBlocked
      ? 'RECIPIENT_NOT_AUTHORIZED'
      : 'DELIVERY_ATTEMPT_REJECTED';
    return jsonResponse({ error_code: code, message: msg }, status);
  }

  const resendApiKey = Deno.env.get('RESEND_API_KEY');
  const resendFromEmail = Deno.env.get('RESEND_FROM_EMAIL');
  if (!resendApiKey || !resendFromEmail) {
    await supabase.rpc('mark_statement_delivery_failed', {
      p_delivery_id: deliveryId,
      p_failure_code: 'PROVIDER_NOT_CONFIGURED',
      p_failure_message: 'EMAIL PROVIDER CONFIGURATION REQUIRED',
    });
    return jsonResponse(
      {
        error_code: 'EMAIL_PROVIDER_CONFIGURATION_REQUIRED',
        message: 'EMAIL PROVIDER CONFIGURATION REQUIRED',
        delivery_id: deliveryId,
      },
      503,
    );
  }

  // Load canonical statement snapshot details + flat/member names
  const [{ data: flatRow }, { data: cats }, { data: stmtMembers }, { data: profiles }] =
    await Promise.all([
      supabase.from('flats').select('name').eq('id', stmt.flat_id).maybeSingle(),
      supabase
        .from('monthly_statement_categories')
        .select('category, total_paise, expense_count')
        .eq('statement_id', stmt.id)
        .order('total_paise', { ascending: false }),
      supabase
        .from('monthly_statement_members')
        .select('member_id, total_paid_paise, total_share_paise, closing_outstanding_paise')
        .eq('statement_id', stmt.id),
      supabase
        .from('flat_member_profiles')
        .select('id, user_id, full_name')
        .eq('flat_id', stmt.flat_id),
    ]);

  const nameByMemberId = new Map<string, string>();
  let actorDisplayName = 'FlatMaates Member';
  for (const p of profiles ?? []) {
    const fullName = typeof p.full_name === 'string' && p.full_name.trim()
      ? p.full_name.trim()
      : 'FlatMaates Member';
    nameByMemberId.set(String(p.id), fullName);
    if (p.user_id === userData.user.id) {
      actorDisplayName = fullName;
    }
  }

  let pdfBytes: Uint8Array;
  try {
    pdfBytes = await generateCanonicalPdfBytes({
      statement: stmt,
      flatName: typeof flatRow?.name === 'string' ? flatRow.name : 'FlatMaates Flat',
      categories: cats ?? [],
      members: (stmtMembers ?? []).map((m) => ({
        name: nameByMemberId.get(String(m.member_id)) ?? 'FlatMaates Member',
        paid: Number(m.total_paid_paise ?? 0),
        share: Number(m.total_share_paise ?? 0),
        outstanding: Number(m.closing_outstanding_paise ?? 0),
      })),
    });

    if (
      pdfBytes.length < 5 ||
      String.fromCharCode(...pdfBytes.slice(0, 5)) !== '%PDF-'
    ) {
      throw new Error('Generated PDF failed %PDF- integrity check');
    }
  } catch {
    await supabase.rpc('mark_statement_delivery_failed', {
      p_delivery_id: deliveryId,
      p_failure_code: 'PDF_GENERATION_FAILED',
      p_failure_message: 'Unable to generate finalized statement PDF.',
    });
    return jsonResponse(
      {
        error_code: 'PDF_GENERATION_FAILED',
        message: 'Unable to generate finalized statement PDF.',
        delivery_id: deliveryId,
      },
      500,
    );
  }

  const periodFull = formatPeriodRange(String(stmt.period_start_at), String(stmt.period_end_at));
  const filename = `FlatMaates-${MONTHS_FULL[monthIdx]}-${yearStr}-Statement.pdf`;
  const textBody = [
    `Hello ${actorDisplayName},`,
    '',
    'Your finalized FlatMaates monthly financial statement is attached.',
    '',
    'Statement period:',
    periodFull,
    '',
    'The attached PDF represents the finalized statement snapshot for this period.',
    '',
    'Regards,',
    'FlatMaates',
  ].join('\n');

  let providerRes: Response;
  try {
    providerRes = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
        'Idempotency-Key': String(deliveryId),
      },
      body: JSON.stringify({
        from: resendFromEmail,
        to: [userData.user.email],
        subject,
        text: textBody,
        attachments: [
          {
            filename,
            content: encodeBase64(pdfBytes),
          },
        ],
      }),
      signal: AbortSignal.timeout(15000),
    });
  } catch {
    await supabase.rpc('mark_statement_delivery_failed', {
      p_delivery_id: deliveryId,
      p_failure_code: 'NETWORK_ERROR',
      p_failure_message: 'Network error communicating with email provider.',
    });
    return jsonResponse(
      {
        error_code: 'NETWORK_ERROR',
        message: 'Network error communicating with email provider.',
        delivery_id: deliveryId,
      },
      502,
    );
  }

  if (!providerRes.ok) {
    let providerBody: { name?: string; message?: string } | null = null;
    try {
      const parsedErr = await providerRes.json();
      if (parsedErr && typeof parsedErr === 'object') {
        providerBody = {
          name: typeof parsedErr.name === 'string' ? parsedErr.name : undefined,
          message: typeof parsedErr.message === 'string' ? parsedErr.message : undefined,
        };
      }
    } catch {
      providerBody = null;
    }
    const mapped = mapResendError(providerRes.status, providerBody);
    console.error(
      JSON.stringify({
        statement_id: statementId,
        delivery_id: deliveryId,
        provider_http_status: providerRes.status,
        provider_error_name: providerBody?.name ?? null,
        provider_error_message: providerBody?.message ?? null,
        classification: mapped.code,
      }),
    );
    await supabase.rpc('mark_statement_delivery_failed', {
      p_delivery_id: deliveryId,
      p_failure_code: mapped.code,
      p_failure_message: mapped.message,
    });
    return jsonResponse(
      { error_code: mapped.code, message: mapped.message, delivery_id: deliveryId },
      providerRes.status === 429 ? 429 : 502,
    );
  }

  let externalRef: string | null = null;
  try {
    const parsed = await providerRes.json();
    if (parsed && typeof parsed.id === 'string') {
      externalRef = parsed.id;
    }
  } catch {
    await supabase.rpc('mark_statement_delivery_failed', {
      p_delivery_id: deliveryId,
      p_failure_code: 'PROVIDER_ERROR',
      p_failure_message: 'Malformed response from email provider.',
    });
    return jsonResponse(
      {
        error_code: 'PROVIDER_ERROR',
        message: 'Malformed response from email provider.',
        delivery_id: deliveryId,
      },
      502,
    );
  }

  const { data: updatedDelivery, error: markErr } = await supabase.rpc(
    'mark_statement_delivery_sent',
    {
      p_delivery_id: deliveryId,
      p_external_reference: externalRef,
    },
  );

  console.log(
    JSON.stringify({
      statement_id: statementId,
      delivery_id: deliveryId,
      provider_http_status: providerRes.status,
      classification: 'SENT',
    }),
  );

  if (markErr || !updatedDelivery) {
    return jsonResponse(
      {
        error_code: 'DELIVERY_UPDATE_FAILED',
        message: 'Email accepted by provider, but delivery status update failed.',
        delivery_id: deliveryId,
      },
      500,
    );
  }

  return jsonResponse({ delivery: updatedDelivery }, 200);
});
