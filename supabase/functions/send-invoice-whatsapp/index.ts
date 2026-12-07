// Supabase Edge Function: sends a PDF document via WhatsApp Cloud API.
// Secrets required: WHATSAPP_TOKEN, WHATSAPP_PHONE_NUMBER_ID.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
serve(async (req) => {
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405 });
  const auth = req.headers.get("Authorization");
  if (!auth) return new Response("Unauthorized", { status: 401 });
  const { to, documentUrl, filename, caption } = await req.json();
  if (!to || !documentUrl) return Response.json({ error: "to and documentUrl are required" }, { status: 400 });
  const token = Deno.env.get("WHATSAPP_TOKEN");
  const phoneId = Deno.env.get("WHATSAPP_PHONE_NUMBER_ID");
  if (!token || !phoneId) return Response.json({ error: "WhatsApp Cloud API secrets are not configured" }, { status: 500 });
  const digits = String(to).replace(/\D/g, "");
  const response = await fetch(`https://graph.facebook.com/v21.0/${phoneId}/messages`, {
    method: "POST", headers: { "Authorization": `Bearer ${token}`, "Content-Type": "application/json" },
    body: JSON.stringify({ messaging_product: "whatsapp", recipient_type: "individual", to: digits,
      type: "document", document: { link: documentUrl, filename: filename || "Factura-MUST-TECH.pdf", caption: caption || "Factura comercial de MUST TECH" } })
  });
  const result = await response.json();
  return Response.json(result, { status: response.status });
});
