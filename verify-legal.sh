#!/usr/bin/env bash
# Aserciones de los criterios de aceptación del spec legal.
# Uso: bash verify-legal.sh   — sale 1 si alguna falla.
set -u
fail=0
assert_absent() {
  if rg -qi "$1" ./*.html; then
    echo "FALLA: sigue presente → $1"; fail=1
  else
    echo "OK: ausente → $1"
  fi
}
assert_present() {
  if rg -qi "$1" "$2"; then
    echo "OK: presente en $2 → $1"
  else
    echo "FALLA: falta en $2 → $1"; fail=1
  fi
}

assert_absent "no recopila datos de uso"
assert_absent "ningún dato de tus clientes se almacena"
assert_absent "Application Support/PlanIA"
assert_absent "APPDATA"
assert_absent "intencional y permanente"
assert_absent "conexiones externas son tres"
assert_absent "No utiliza cookies de rastreo"

# El resumen del encabezado promete cinco servicios externos: la seccion de
# detalle tiene que documentarlos a los cinco o el documento se contradice.
for s in Anthropic Meta Firebase MercadoPago Paddle; do
  assert_present "$s" privacidad.html
done

# ── Task 4: terminos.html ───────────────────────────────────────────────────
assert_present "mantener indemne" terminos.html
assert_present "si los hubiera" terminos.html
assert_present "puede no ser único" terminos.html
assert_present "Merchant of Record" terminos.html
assert_present "14 días" terminos.html
assert_present "país de residencia" terminos.html
assert_present "tercera denuncia fundada" terminos.html
assert_absent "el contenido generado con IA dentro de PlanIA es tuyo"

# PlanIA nunca ofrece indemnidad de propiedad intelectual a sus usuarios
# (decision D3 del spec): no puede financiar una defensa. Si alguna vez
# aparece la promesa inversa, esto tiene que gritar.
assert_present "no</strong> te ofrece indemnidad" terminos.html

# Dato fiscal obligatorio (Ley 24.240 art. 4 y Res. 104/2005). El marcador
# hace fallar la verificacion a proposito: sin CUIT real no se publica.
if rg -q "COMPLETAR-CUIT" terminos.html; then
  echo "FALLA: falta cargar el CUIT real en terminos.html"; fail=1
else
  echo "OK: CUIT cargado"
fi

# ── Task 5: privacidad.html al estandar GDPR ────────────────────────────────
assert_present "encargado del tratamiento" privacidad.html
assert_present "base legal" privacidad.html
assert_present "AAIP" privacidad.html
assert_present "AEPD" privacidad.html
assert_present "conservación" privacidad.html
assert_present "oposición" privacidad.html
assert_present "limitación del tratamiento" privacidad.html
assert_present "transferencias internacionales" privacidad.html
assert_present "dpa.html" privacidad.html
assert_present "cookies.html" privacidad.html

# ── Task 6: copyright.html ──────────────────────────────────────────────────
assert_present "buena fe" copyright.html
assert_present "contranotificación" copyright.html
assert_present "infractores reiterados" copyright.html
assert_present "api/copyright-claim" copyright.html
assert_present "512" copyright.html
assert_present "tercera denuncia fundada" copyright.html

# No se puede afirmar que hay agente DMCA registrado hasta que el tramite ante
# la US Copyright Office este hecho. Seria la misma clase de afirmacion falsa
# que vinimos a limpiar.
if rg -qi "agente designado|agente registrado|designated agent" copyright.html; then
  echo "FALLA: copyright.html afirma tener agente DMCA sin que el tramite este hecho"; fail=1
else
  echo "OK: no se afirma un agente DMCA inexistente"
fi

# ── Task 7: cookies.html y banner de consentimiento ─────────────────────────
assert_present "_ga" cookies.html
assert_present "esenciales" cookies.html
assert_present "cookie-consent.js" cookies.html

# GA no puede cargarse de forma incondicional en ninguna pagina: las cookies
# analiticas necesitan consentimiento previo. El unico lugar donde puede
# aparecer la URL de googletagmanager es dentro del modulo de consentimiento,
# que la inyecta solo despues del "aceptar".
if rg -q "googletagmanager" ./*.html; then
  echo "FALLA: alguna pagina carga GA sin consentimiento previo"; fail=1
else
  echo "OK: ninguna pagina carga GA de forma incondicional"
fi

for page in index.html terminos.html privacidad.html arrepentimiento.html copyright.html cookies.html; do
  assert_present "cookie-consent.js" "$page"
done

# Rechazar tiene que costar lo mismo que aceptar (consentimiento libre).
if rg -q 'data-consent="rejected"' js/cookie-consent.js && rg -q 'data-consent="accepted"' js/cookie-consent.js; then
  echo "OK: el banner ofrece aceptar y rechazar"
else
  echo "FALLA: el banner no ofrece ambas opciones"; fail=1
fi

# ── Task 8: dpa.html ────────────────────────────────────────────────────────
for s in Anthropic Firebase Meta Railway MercadoPago Paddle; do
  assert_present "$s" dpa.html
done
assert_present "72 horas" dpa.html
assert_present "subencargado" dpa.html
assert_present "art. 28" dpa.html
assert_present "cookie-consent.js" dpa.html

# Compromiso explicito que los clientes preguntan y que hay que poder sostener.
assert_present "no los usamos para entrenar modelos" dpa.html

# ── Pixel de Meta ───────────────────────────────────────────────────────────
# El pixel se carga en planiat.com y en app.planiat.com. Estas afirmaciones
# eran ciertas antes y dejaron de serlo: si alguna vuelve, el documento miente
# sobre lo que el sitio hace con los datos de sus visitantes.
assert_absent "No usamos pixeles publicitarios"
assert_absent "no hay analytics ni telemetría; en el sitio público"
assert_absent "ni compartimos datos con anunciantes"

# La contracara: el pixel tiene que estar documentado con nombre y duracion.
assert_present "_fbp" cookies.html
assert_present "_fbc" cookies.html
assert_present "plania_cookie_consent" cookies.html
assert_present "píxel de Meta" privacidad.html
assert_present "de marketing" privacidad.html

# Meta es CORRESPONSABLE del tratamiento del pixel, no encargado: decide por su
# cuenta que hace con esos datos. Confundirlo cambia el regimen legal aplicable.
assert_present "corresponsable" privacidad.html

# El pixel no puede cargarse antes del consentimiento en ninguno de los dos
# repos. Si aparece un snippet suelto fuera del gate, esto tiene que gritar.
if rg -q "connect.facebook.net" ./*.html; then
  echo "FALLA: el pixel esta incrustado en el HTML, fuera del gate de consentimiento"; fail=1
else
  echo "OK: el pixel solo se carga desde cookie-consent.js"
fi

# El <noscript><img src=".../tr?id=..."> que Meta entrega junto al snippet se
# dispara al cargar la pagina, sin pasar por ningun gate. Es HTML estatico: no
# hay forma de condicionarlo al consentimiento. Por eso se omite a proposito, y
# esto existe para que no lo pegue nadie "porque venia en el codigo de Meta".
if rg -q "facebook.com/tr" ./*.html; then
  echo "FALLA: el pixel <noscript> se dispara sin consentimiento"; fail=1
else
  echo "OK: sin pixel <noscript>"
fi

# ── Medicion de origen de registros ─────────────────────────────────────────
# La app guarda de donde llego cada cuenta y, si la persona quiere contarlo,
# como nos conocio. La politica tiene que decirlo antes de que la app lo guarde.
assert_present "de dónde llegaste" privacidad.html
assert_present "cómo nos conociste" privacidad.html

# ── Convocatoria Pro para community managers ───────────────────────────────
# El formulario de planiat.com/convocatoria guarda nombre, correo, WhatsApp e
# Instagram. La politica tiene que nombrar la finalidad y el plazo antes de que
# la pagina se publique.
assert_present "selección de participantes de la convocatoria Pro" privacidad.html
assert_present "31 de marzo de 2027" privacidad.html

# ── Seguridad tanda 2, S7: los legales reflejan el tratamiento real ─────────
# Cada proveedor que recibe o aloja datos tiene que estar nombrado. Canva y
# Telegram no figuraban en ningun lado; Railway y Hostinger faltaban en
# privacidad; Turnstile entra con el captcha de los formularios publicos.
for s in Canva Telegram Railway Hostinger "Cloudflare Turnstile"; do
  assert_present "$s" privacidad.html
done

# Donde viven los tokens de Meta y Canva despues de S1: solo los lee el
# servidor, el navegador no los recibe y los respaldos no los llevan.
assert_present "únicamente nuestro servidor" privacidad.html
assert_present "nunca el token" privacidad.html
assert_present "tampoco se incluyen en los respaldos" privacidad.html
assert_present "Tokens de Meta y de Canva" privacidad.html
# La descripcion vieja decia que el token quedaba al alcance de tu usuario.
assert_absent "lo restringen a tu usuario"

# La IP se guarda con los pedidos de arrepentimiento y las denuncias de
# copyright, y se usa para los limites de frecuencia.
assert_present 'id="ip"' privacidad.html
assert_present "dirección IP" privacidad.html
assert_present "huella" privacidad.html

# Convocatoria: las respuestas pasan por Anthropic y el aviso llega por
# Telegram. La frase vieja negaba cualquier tercero.
assert_present "No le enviamos tu nombre, tu correo, tu WhatsApp ni tu usuario de Instagram" privacidad.html
assert_absent "no se comparten con terceros ni se usan para publicidad"
# El resumen contaba cinco servicios externos; ya no son cinco.
assert_absent "se comunica PlanIA son cinco"

# Telegram recibe datos completos en dos avisos: tiene que decirlo.
assert_present "canal interno de avisos" privacidad.html
assert_present "sin enmascarar" privacidad.html

# terminos.html: Paddle y Canva en la lista de servicios de los que depende.
assert_present "MercadoPago o a Paddle" terminos.html
assert_present "API de Canva" terminos.html
assert_present "Firebase, Canva, MercadoPago o Paddle" terminos.html

# dpa.html: los proveedores nuevos, con su papel explicado.
for s in Canva Telegram Cloudflare Hostinger; do
  assert_present "$s" dpa.html
done
assert_present "no son subencargados" dpa.html

# cookies.html: lo que agregan Turnstile y la conexion con Canva.
assert_present "Turnstile" cookies.html
assert_present "canva_state" cookies.html

# Frases viejas que el codigo desmiente: los datos van a Anthropic y los
# errores llegan a nuestro equipo.
assert_absent "No vemos qué hacés dentro de la aplicación"
assert_absent "únicamente con tu cuenta. No se comparten con terceros"
assert_absent "<strong>No se comparten con terceros"

# Registros de errores: se guardan con correo, pantalla y navegador.
assert_present "Registros de errores" privacidad.html
assert_present "user agent" privacidad.html

# El chat de ayuda manda los mensajes a Anthropic.
assert_present "mensajes que escribís en el chat de ayuda" privacidad.html

# Base legal de los formularios publicos, la IP y los avisos internos.
assert_present "art. 34 de la Ley 24.240" privacidad.html
assert_present "verificación contra bots" privacidad.html
assert_present "avisos internos a nuestro equipo por Telegram" privacidad.html

# Ninguna decision solo automatizada en la convocatoria (art. 22 RGPD).
assert_present "art. 22 del Reglamento" privacidad.html
assert_present "basada únicamente en un tratamiento automatizado" privacidad.html

# Transferencias: pais de cada proveedor nuevo.
assert_present "Australia" privacidad.html
assert_present "Emiratos Árabes Unidos" privacidad.html
assert_present "Lituania" privacidad.html

# Conservacion de los pedidos de arrepentimiento y de los registros de error.
assert_present "Pedidos de arrepentimiento:</strong> 5 años" privacidad.html
assert_present "Registros de errores:</strong> mientras" privacidad.html

# Rutas Digitales es un nombre de fantasia: el responsable es su titular.
assert_absent "propiedad de Rutas Digitales y"
assert_present "Responsable del tratamiento:</strong> Pedro Cruz" privacidad.html
assert_present "Proveedor y titular:</strong> Pedro Cruz" terminos.html
assert_present "nombre de fantasía" terminos.html

# Fecha de la ultima actualizacion de cada pagina tocada.
for page in privacidad.html terminos.html dpa.html cookies.html; do
  assert_present "Última actualización: diciembre de 2026" "$page"
done

exit $fail
