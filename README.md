# MUST TECH — Tienda online + CRM (base Supabase)

## Estado de esta entrega
Incluye tienda adaptable, categorías agrupadas, iconos grandes por producto, carrito, formulario en 3 pasos, PDF de solicitud, guardado de pedidos en Supabase cuando configures las claves, CRM con login y gestión de estados/pagos, y generación de factura comercial PDF.

**No está conectado a tus cuentas todavía:** no tenemos el URL/anon key de tu proyecto Supabase ni las credenciales de Meta WhatsApp Business. Debes introducirlas tú en los pasos de abajo. No compartas aquí contraseñas ni la `service_role key`.

## 1. Publicar la tienda gratis en GitHub Pages
1. Descomprime el ZIP.
2. En GitHub crea un repositorio, por ejemplo `must-tech`.
3. Sube todos los archivos y carpetas manteniendo la estructura (`index.html`, `app.js`, `styles.css`, `config.js`, `admin.html`, `admin.js`, `admin.css`, `supabase/`).
4. En GitHub abre **Settings → Pages**.
5. En **Build and deployment**, selecciona **Deploy from a branch**, rama `main`, carpeta `/ (root)` y guarda.
6. Espera a que GitHub Pages genere la URL. Tu tienda será esa URL y el CRM estará en la misma URL seguida de `/admin.html`.
7. Para usar dominio propio, se configura después en GitHub Pages.

## 2. Crear Supabase
1. Entra a https://supabase.com y crea un proyecto nuevo.
2. Guarda la contraseña de base de datos en un gestor seguro.
3. Abre **SQL Editor → New query**.
4. Copia y ejecuta todo `supabase/schema.sql`.
5. Ve a **Project Settings → API** y copia el Project URL y la publishable/anon key.
6. Edita `config.js`:
   - `supabaseUrl`: tu URL real del proyecto.
   - `supabaseAnonKey`: tu publishable/anon key (también conocida como anon public key en proyectos antiguos).
   - Nunca pongas la `service_role` key en archivos públicos.
7. Sube el `config.js` actualizado a GitHub.

### Crear usuario administrador
1. En Supabase abre **Authentication → Users → Add user** y crea tu usuario con correo y contraseña.
2. Copia el UUID del usuario creado.
3. En **SQL Editor**, ejecuta (sustituye UUID y nombre):

```sql
insert into public.profiles (id, full_name, role)
values ('UUID-DEL-USUARIO', 'Administrador MUST TECH', 'admin');
```

4. Abre `TU-URL/admin.html` e inicia sesión con ese correo y contraseña.
5. Si no se puede entrar, revisa que el perfil exista y que el UUID corresponda al usuario autenticado.

## 3. Prueba completa antes de anunciar
1. Abre la tienda desde la URL pública.
2. Añade un producto al carrito.
3. Completa los tres pasos del formulario y crea un pedido de prueba.
4. Se descargará un PDF y se abrirá WhatsApp con un mensaje preparado. El cliente debe adjuntar el PDF en el chat y pulsar **Enviar**.
5. Entra a `/admin.html`; el pedido debe aparecer en Pedidos recientes.
6. Abre el pedido, confirma el pago solo después de verificarlo en Yappy y cambia su estado.
7. Genera la factura comercial PDF desde el CRM.

## 4. WhatsApp: qué está y qué falta
- El botón de la tienda abre WhatsApp con el texto del pedido; por restricciones de WhatsApp, una web normal no puede adjuntar silenciosamente un archivo al chat. El cliente adjunta el PDF descargado y envía el mensaje.
- `supabase/functions/send-invoice-whatsapp/index.ts` es una Edge Function preparada para enviar una factura PDF por WhatsApp Cloud API. Para activarla necesitas Meta Business, una cuenta/número de WhatsApp Business Platform, un token válido y el Phone Number ID. Configura los secretos `WHATSAPP_TOKEN` y `WHATSAPP_PHONE_NUMBER_ID`, despliega la función y llama desde el CRM con un PDF alojado y una URL accesible por Meta (por ejemplo URL firmada de Storage).
- WhatsApp tiene reglas de consentimiento y plantillas para conversaciones iniciadas por la empresa. No se envían mensajes hasta configurar y cumplir esos requisitos.

## 5. Precios, logo y servicios
- Los precios del catálogo son valores de ejemplo en USD. Revisa y cambia cada `price` dentro del arreglo `products` en `app.js` antes de publicar.
- Para añadir o quitar un servicio, edita ese mismo arreglo. Cada elemento tiene `id`, `cat`, `icon`, `name`, `desc`, `price` y `unit`.
- El logo oficial se deja pendiente para integrarlo al final cuando se adjunte el archivo original en buena calidad. No se debe redibujar ni modificar el logo oficial.
- El precio se muestra como estimado cuando el producto es “desde”; confírmalo con el cliente antes de cobrar.

## 6. Seguridad y facturación
- El SQL activa RLS: visitantes pueden insertar solicitudes y sus líneas, pero no leer pedidos; solo personal con perfil puede consultar/actualizar el CRM.
- La clave pública Supabase está diseñada para estar en frontend; RLS es lo que protege los datos. Nunca publiques `service_role` ni tokens de WhatsApp.
- Esta versión crea una **solicitud de pedido** y una **factura comercial PDF no fiscal**. No sustituye una factura fiscal electrónica ni acredita cumplimiento tributario en Panamá. Confirma los requisitos fiscales aplicables antes de usarla como factura oficial.
- Antes de recibir pedidos reales, añade política de privacidad, aviso de tratamiento de datos, términos de servicio, backups y prueba de recuperación.

## Archivos principales
- `index.html`, `styles.css`, `app.js`: tienda.
- `config.js`: claves públicas de Supabase (placeholders).
- `admin.html`, `admin.css`, `admin.js`: CRM.
- `supabase/schema.sql`: tablas, roles y políticas RLS.
- `supabase/functions/send-invoice-whatsapp/index.ts`: función base de envío de PDF por WhatsApp Cloud API.
