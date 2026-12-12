// File: server/src/index.js
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import dotenv from 'dotenv';
import express from 'express';
import crypto from 'node:crypto';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
dotenv.config({ path: path.join(__dirname, '..', '.env') });

const app = express();
app.use(express.json({ limit: '64kb' }));
app.use((req, res, next) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type,Authorization');
  if (req.method === 'OPTIONS') return res.sendStatus(204);
  next();
});

const port = Number(process.env.PORT || 8080);
const serverKey = process.env.MIDTRANS_SERVER_KEY;
const signatureKey = process.env.MIDTRANS_SIGNATURE_KEY || serverKey;
const production = process.env.MIDTRANS_IS_PRODUCTION === 'true';
const snapBase = production ? 'https://app.midtrans.com' : 'https://app.sandbox.midtrans.com';
const apiBase = production ? 'https://api.midtrans.com' : 'https://api.sandbox.midtrans.com';
const orders = new Map();
const dataFile = path.join(__dirname, '..', 'data', 'orders.json');

try {
  const savedOrders = JSON.parse(fs.readFileSync(dataFile, 'utf8'));
  for (const order of savedOrders) orders.set(order.orderId, order);
} catch {
  // File orders.json dibuat otomatis saat transaksi pertama disimpan.
}

function persistOrders() {
  fs.mkdirSync(path.dirname(dataFile), { recursive: true });
  fs.writeFileSync(dataFile, JSON.stringify([...orders.values()], null, 2));
}

function getAuthHeader() {
  return `Basic ${Buffer.from(`${serverKey}:`).toString('base64')}`;
}

async function parseJsonSafe(response) {
  const text = await response.text();
  if (!text) return {};
  try {
    return JSON.parse(text);
  } catch {
    return { raw: text };
  }
}

app.get('/health', (_req, res) => res.json({ status: 'ok' }));

app.post('/api/payments/snap', async (req, res) => {
  if (!serverKey) return res.status(503).json({ error: 'Payment gateway belum dikonfigurasi.' });
  const { orderId, amount, items = [] } = req.body ?? {};
  if (typeof orderId !== 'string' || !/^[A-Za-z0-9._~-]{1,50}$/.test(orderId)) {
    return res.status(400).json({ error: 'orderId tidak valid.' });
  }
  if (!Number.isInteger(amount) || amount < 1 || amount > 500000000) {
    return res.status(400).json({ error: 'amount harus berupa nominal IDR positif.' });
  }
  if (!Array.isArray(items) || items.length > 100) return res.status(400).json({ error: 'items tidak valid.' });

  const itemDetails = items.map((item) => ({
    id: String(item.id ?? 'item').slice(0, 50),
    price: Math.max(0, Math.trunc(Number(item.price) || 0)),
    quantity: Math.max(1, Math.min(99, Math.trunc(Number(item.quantity) || 1))),
    name: String(item.name ?? 'Barang').slice(0, 50),
  }));
  const itemTotal = itemDetails.reduce((sum, item) => sum + item.price * item.quantity, 0);
  if (itemTotal !== amount) return res.status(400).json({ error: 'Jumlah item tidak sama dengan total transaksi.' });

  const payload = {
    transaction_details: { order_id: orderId, gross_amount: amount },
    item_details: itemDetails,
  };
  try {
    const response = await fetch(`${snapBase}/snap/v1/transactions`, {
      method: 'POST',
      headers: {
        authorization: getAuthHeader(),
        'content-type': 'application/json',
        accept: 'application/json',
      },
      body: JSON.stringify(payload),
    });
    const result = await parseJsonSafe(response);
    console.error('Midtrans snap detail:', response.status, JSON.stringify(result));
    if (!response.ok) {
      return res.status(response.status).json({ error: result.error_messages?.join(' ') || 'Gagal membuat pembayaran.' });
    }
    const orderRecord = {
      orderId,
      amount,
      status: 'pending',
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
    };
    orders.set(orderId, orderRecord);
    persistOrders();
    return res.status(201).json({ orderId, token: result.token, redirectUrl: result.redirect_url, status: 'pending' });
  } catch (error) {
    console.error('Midtrans request failed:', error.message);
    return res.status(502).json({ error: 'Tidak dapat menghubungi Midtrans.' });
  }
});

app.get('/api/payments/:orderId', async (req, res) => {
  if (!serverKey) return res.status(503).json({ error: 'Payment gateway belum dikonfigurasi.' });
  const orderId = req.params.orderId;
  const localOrder = orders.get(orderId);
  if (!localOrder) return res.status(404).json({ error: 'Transaksi tidak ditemukan.' });
  if (localOrder.status === 'cancel') {
    return res.json({ orderId, status: 'cancel', paymentType: localOrder.paymentType ?? null });
  }
  try {
    const response = await fetch(`${apiBase}/v2/${encodeURIComponent(orderId)}/status`, {
      headers: { authorization: getAuthHeader(), accept: 'application/json' },
    });
    const result = await parseJsonSafe(response);
    if (!response.ok) {
      if (response.status === 404 || result.status_code === '404') {
        return res.json({ orderId, status: localOrder.status, paymentType: null });
      }
      return res.status(response.status).json({ error: 'Status belum tersedia dari Midtrans.' });
    }
    const amountMatches = Number(result.gross_amount) === localOrder.amount && result.currency === 'IDR';
    const status = amountMatches && (result.transaction_status === 'settlement' ||
      (result.transaction_status === 'capture' && result.fraud_status === 'accept'))
      ? 'paid'
      : result.transaction_status;
    localOrder.status = status;
    localOrder.paymentType = result.payment_type ?? localOrder.paymentType ?? null;
    localOrder.updatedAt = new Date().toISOString();
    persistOrders();
    return res.json({ orderId, status, paymentType: localOrder.paymentType ?? null });
  } catch (error) {
    console.error('Midtrans status lookup failed:', error.message);
    return res.status(502).json({ error: 'Tidak dapat mengecek status pembayaran.' });
  }
});

app.post('/api/payments/:orderId/cancel', async (req, res) => {
  if (!serverKey) return res.status(503).json({ error: 'Payment gateway belum dikonfigurasi.' });
  const orderId = req.params.orderId;
  if (!/^[A-Za-z0-9._~-]{1,50}$/.test(orderId)) {
    return res.status(400).json({ error: 'orderId tidak valid.' });
  }

  const localOrder = orders.get(orderId);
  if (!localOrder) return res.status(404).json({ error: 'Transaksi tidak ditemukan.' });

  if (localOrder.status === 'paid' || localOrder.status === 'settlement') {
    return res.status(409).json({
      error: 'Transaksi sudah lunas (paid) dan tidak dapat dibatalkan.',
      status: localOrder.status,
    });
  }

  if (localOrder.status === 'cancel') {
    return res.json({ orderId, status: 'cancel', message: 'Transaksi sudah dibatalkan.' });
  }

  try {
    // 1. Pastikan transaksi belum terlanjur dibayar di sisi Midtrans
    const statusRes = await fetch(`${apiBase}/v2/${encodeURIComponent(orderId)}/status`, {
      headers: { authorization: getAuthHeader(), accept: 'application/json' },
    });
    const statusData = await parseJsonSafe(statusRes);
    const currentTxStatus = statusData.transaction_status;

    if (
      statusRes.ok &&
      (currentTxStatus === 'settlement' ||
        (currentTxStatus === 'capture' && statusData.fraud_status === 'accept'))
    ) {
      localOrder.status = 'paid';
      localOrder.updatedAt = new Date().toISOString();
      persistOrders();
      return res.status(409).json({
        error: 'Transaksi sudah terlanjur dibayar (paid) di Midtrans.',
        status: 'paid',
      });
    }

    if (currentTxStatus === 'cancel' || currentTxStatus === 'expire' || currentTxStatus === 'deny') {
      localOrder.status = currentTxStatus;
      localOrder.cancelledAt = new Date().toISOString();
      localOrder.updatedAt = new Date().toISOString();
      persistOrders();
      return res.json({
        orderId,
        status: currentTxStatus,
        message: `Transaksi sudah berstatus ${currentTxStatus}.`,
      });
    }

    // 2. Coba kirim permintaan cancel ke Core API Midtrans
    const response = await fetch(`${apiBase}/v2/${encodeURIComponent(orderId)}/cancel`, {
      method: 'POST',
      headers: {
        authorization: getAuthHeader(),
        'content-type': 'application/json',
        accept: 'application/json',
      },
      body: JSON.stringify({}),
    });
    const result = await parseJsonSafe(response);
    console.error('Midtrans cancel detail:', response.status, JSON.stringify(result));

    // 3. Jika Midtrans menolak dengan 403/404/412 (sesi Snap belum masuk Core API atau kanal tidak mendukung cancel),
    //    batalkan pesanan secara lokal karena statusnya dipastikan belum paid.
    if (
      response.status === 403 ||
      response.status === 404 ||
      response.status === 412 ||
      result.status_code === '404' ||
      result.status_code === '412'
    ) {
      localOrder.status = 'cancel';
      localOrder.cancelledAt = new Date().toISOString();
      localOrder.updatedAt = new Date().toISOString();
      orders.set(orderId, localOrder);
      persistOrders();
      return res.json({
        orderId,
        status: 'cancel',
        message: 'Pesanan berhasil dibatalkan.',
      });
    }

    if (!response.ok) {
      return res.status(response.status).json({
        error: result.status_message || result.error_messages?.join(' ') || 'Gagal membatalkan transaksi di Midtrans.',
        midtransStatus: result.status_code ?? null,
      });
    }

    const updatedStatus = result.transaction_status || 'cancel';
    localOrder.status = updatedStatus;
    localOrder.cancelledAt = new Date().toISOString();
    localOrder.updatedAt = new Date().toISOString();
    orders.set(orderId, localOrder);
    persistOrders();

    return res.json({
      orderId,
      status: updatedStatus,
      message: 'Transaksi berhasil dibatalkan.',
    });
  } catch (error) {
    console.error('Midtrans cancel failed:', error.message);
    return res.status(502).json({ error: 'Tidak dapat menghubungi Midtrans untuk membatalkan transaksi.' });
  }
});

app.post('/api/payments/notification', (req, res) => {
  const body = req.body ?? {};
  const order = orders.get(body.order_id);
  if (!order || !signatureKey) return res.status(404).json({ error: 'Transaksi tidak dikenal.' });
  const expected = crypto.createHash('sha512')
    .update(`${body.order_id}${body.status_code}${body.gross_amount}${signatureKey}`)
    .digest('hex');
  const received = String(body.signature_key ?? '');
  const valid = received.length === expected.length && crypto.timingSafeEqual(Buffer.from(received), Buffer.from(expected));
  if (!valid || Number(body.gross_amount) !== order.amount || body.currency !== 'IDR') {
    return res.status(401).json({ error: 'Signature atau nominal tidak valid.' });
  }
  order.status = body.transaction_status === 'settlement' ||
    (body.transaction_status === 'capture' && body.fraud_status === 'accept')
    ? 'paid'
    : body.transaction_status;
  order.paymentType = body.payment_type ?? null;
  order.updatedAt = new Date().toISOString();
  persistOrders();
  return res.json({ status: 'ok' });
});

app.listen(port, () => console.log(`Kasir Swalayan API listening on :${port}`));