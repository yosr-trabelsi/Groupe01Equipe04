const nodemailer = require('nodemailer');

function getConfig() {
  const user = process.env.SMTP_USER || process.env.EMAIL_USER;
  const rawPass = process.env.SMTP_PASS || process.env.EMAIL_APP_PASSWORD;
  if (!user || !rawPass) return null;

  const port = Number(process.env.SMTP_PORT || 587);
  return {
    host: process.env.SMTP_HOST || 'smtp.gmail.com',
    port,
    secure: port === 465,
    auth: { user, pass: String(rawPass).replace(/\s+/g, '') },
    from: process.env.EMAIL_FROM || `CampusSave <${user}>`,
  };
}

const escapeHtml = (value) =>
  String(value ?? '').replace(/[&<>"']/g, (c) => (
    { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]
  ));

function formatMoney(value) {
  const n = Number(value);
  if (!Number.isFinite(n)) return '-';
  const s = n.toFixed(3).replace(/0+$/, '').replace(/\.$/, '');
  return `${s.replace('.', ',')} TND`;
}

async function sendPaymentReceipt({
  to,
  name,
  orderId,
  businessName,
  offerTitle,
  quantity,
  totalPrice,
  qrImage,
}) {
  const config = getConfig();
  if (!config || !to) {
    console.warn('E-mail non envoyé : configuration SMTP absente ou adresse manquante.');
    return false;
  }

  const transporter = nodemailer.createTransport({
    host: config.host,
    port: config.port,
    secure: config.secure,
    auth: config.auth,
  });

  const attachments = [];
  let qrHtml = '';
  const match =
    typeof qrImage === 'string' && qrImage.match(/^data:image\/png;base64,(.+)$/);
  if (match) {
    attachments.push({
      filename: 'qrcode.png',
      content: match[1],
      encoding: 'base64',
      cid: 'campussave-qr',
    });
    qrHtml =
      '<p>Présente ce QR code au commerçant pour récupérer ta commande :</p>' +
      '<p><img src="cid:campussave-qr" width="200" height="200" alt="QR code"></p>';
  }

  const html =
    '<div style="font-family:Arial,sans-serif;max-width:520px;margin:auto;color:#222">' +
    '<h2 style="color:#2e7d32">Paiement confirmé ✅</h2>' +
    `<p>Bonjour ${escapeHtml(name || '')},</p>` +
    '<p>Ton paiement a bien été enregistré. Voici le récapitulatif :</p>' +
    '<ul>' +
    `<li><b>Offre :</b> ${escapeHtml(offerTitle || 'Commande CampusSave')}</li>` +
    (businessName ? `<li><b>Commerce :</b> ${escapeHtml(businessName)}</li>` : '') +
    (quantity ? `<li><b>Quantité :</b> ${escapeHtml(quantity)}</li>` : '') +
    `<li><b>Total payé :</b> ${escapeHtml(formatMoney(totalPrice))}</li>` +
    (orderId ? `<li><b>Commande :</b> ${escapeHtml(orderId)}</li>` : '') +
    '</ul>' +
    qrHtml +
    '<p style="color:#777;font-size:12px">CampusSave : ensemble contre le gaspillage alimentaire.</p>' +
    '</div>';

  await transporter.sendMail({
    from: config.from,
    to,
    subject: 'CampusSave : paiement confirmé',
    html,
    attachments,
  });
  return true;
}

// Nom utilisé par le contrôleur de paiement de l'équipe.
function sendPaymentConfirmationEmail({
  to,
  studentName,
  businessName,
  orderTitle,
  quantity,
  amount,
  orderId,
  qrImage,
}) {
  return sendPaymentReceipt({
    to,
    name: studentName,
    orderId,
    businessName,
    offerTitle: orderTitle,
    quantity,
    totalPrice: amount,
    qrImage,
  });
}

module.exports = { sendPaymentReceipt, sendPaymentConfirmationEmail };