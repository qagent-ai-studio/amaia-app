# Tasks

## 1. Contacto de soporte

- [x] 1.1 Crear `lib/services/support_contact.dart` con los números de `CONTACT_PHONE` y `CONTACT_WHATSAPP` y la apertura de WhatsApp con un lanzador inyectable. Verificar en `test/services/support_contact_test.dart` la URL `https://wa.me/56999800342`, el modo externo y los resultados cuando el lanzador devuelve `false` o lanza un error

## 2. Apartado Info

- [x] 2.1 Reemplazar la presentación por el texto nuevo, sin título. Verificar con un test de `InfoPage` que aparece y que no están el título ni el texto anterior
- [x] 2.2 Cambiar la tarjeta de ejecutivo por la de soporte, con «Llamar» y «WhatsApp» y sus mensajes de error. Verificar con tests que se muestran ambos números, que «Llamar» usa +56232362906 aunque `RECIPIENTS_CALL_EMERGENCY` tenga otro valor y que no quedan «ejecutivo», «32 2800 410» ni «9 5421 9767» en `lib/`
- [x] 2.3 Acortar «Permisos requeridos» según el sistema. Verificar con tests el texto y los botones en Android y en iOS
- [x] 2.4 Ampliar `test/accessibility/general_pages_test.dart` para que «Llamar» y «WhatsApp» se enfoquen por separado. Verificar que pasan etiquetas, contraste y escala
- [x] 2.5 Agregar `CONTACT_PHONE` y `CONTACT_WHATSAPP` a `.env`, `.env.dev` y `.env.prod`, y ocultar el dato y el botón que falten. Verificar con tests la lectura, la falta de uno y la falta de ambos
- [x] 2.6 Precargar «Hola, necesito ayuda con AMAIA» en el chat de WhatsApp. Verificar con un test la URL exacta y el texto decodificado

## 3. Verificación general

- [x] 3.1 Ejecutar `flutter test` completo y `flutter analyze` sin avisos nuevos
- [ ] 3.2 En un Android y en un iPhone: «Llamar» marca a soporte, «WhatsApp» abre el chat correcto y, sin WhatsApp instalado, abre el navegador
