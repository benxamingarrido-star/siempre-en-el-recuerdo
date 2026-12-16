# Siempre en el recuerdo — proyecto nativo iOS 0.1

Preparado para Benxamín Garrido Rivas. Código SwiftUI nativo para iPhone e iPad, iOS 17 o posterior. La versión web existente permanece independiente.

## Estado real de entrega
Código fuente y proyecto Xcode preparados. No se ha ejecutado Xcode, compilado, firmado ni probado en un dispositivo Apple. No es un IPA instalable ni una publicación aprobada. El desarrollador debe revisar y corregir cualquier fallo que detecte al compilar y probar.

## Abrir y compilar
1. Descomprimir y abrir SiempreEnElRecuerdo.xcodeproj en un Mac con una versión actual de Xcode compatible con los requisitos vigentes de Apple.
2. Seleccionar el target SiempreEnElRecuerdo. En Signing & Capabilities, elegir el equipo de desarrollo autorizado y sustituir el identificador de bundle de ejemplo por uno disponible. No compartir contraseñas: gestionar los permisos con las herramientas de Apple.
3. Elegir simulador iPhone y ejecutar Product > Build y Product > Run. No hay paquetes externos.
4. Para dispositivo físico, configurar la firma y los permisos correspondientes. Para TestFlight/App Store, configurar la ficha en App Store Connect, archivar y validar con Xcode, subir y completar el proceso de revisión aplicable. La publicación no está automatizada por este archivo.

## Funciones implementadas en el código
- Crear, editar, buscar y eliminar fichas, con confirmación de borrado.
- Fecha, relación personal, texto y fotografía con PhotosPicker.
- Persistencia local JSON mediante escritura atómica y protección de archivos del sistema.
- Avisos anuales locales a las 09:00, sujetos al permiso del usuario. No requiere servidor ni Calendario.
- Exportar y restaurar copias JSON desde Archivos. Importar las copias version 1 de la web, conservando los identificadores. La importación combina registros y actualiza los del mismo identificador; no borra los demás.
- Componentes SwiftUI del sistema, encabezados accesibles, etiquetas de imagen, texto seleccionable y adaptación a Dynamic Type.

## Trasladar los recuerdos de la web
En el navegador original, pulsar Exportar copia de seguridad y guardar mis-recuerdos.json en Archivos. En la app nativa, elegir Restaurar copia nativa o de la web y confirmar. No existe sincronización automática. Las fotos se incluyen en las copias; contienen información personal.

## Límites conocidos y decisiones pendientes
- El aviso del 29 de febrero solo se programa en años bisiestos; decidir con Benxamín si debe trasladarse a otra fecha en otros años.
- iOS limita las notificaciones locales pendientes; comprobar el comportamiento con muchas fichas y diseñar una estrategia si se necesitan más avisos que los que permite el sistema. No prometer avisos ilimitados.
- No hay OCR ni sincronización iCloud propia. El texto de una tarjeta debe transcribirse para acceder a él con VoiceOver.
- No se lee el contenido de las fotos con un servicio externo. No hay analítica, cuentas ni conexiones de red en el código.
- Si el archivo local está dañado, el código bloquea nuevas escrituras para evitar sobrescribirlo. El desarrollador deberá implementar recuperación segura antes de distribución.
- La exportación nativa no está diseñada para ser importada en la web.
- El icono incluido es provisional y puede sustituirse.

## Pruebas obligatorias antes de entregar al usuario
Compilar con el SDK actual; probar creación, edición, persistencia tras cerrar, eliminar y cancelar. Probar importación de copia real web con foto y acentos, exportar/restaurar copia nativa y archivos inválidos; comprobar que un fallo de escritura no destruye los datos. Probar VoiceOver en iPhone real: orden de foco, teclado, selectores, errores, diálogos y restauración. Probar tamaño máximo de letra, contraste, modo oscuro y orientación. Probar avisos con permiso aceptado, denegado y retirado en Ajustes; edición, borrado, cambio horario y 29 de febrero. El desarrollador debe validar los requisitos de privacidad y distribución de Apple antes de publicar, incluyendo las declaraciones de privacidad que correspondan a las APIs utilizadas.

## Comandos orientativos para el desarrollador
xcodebuild -list -project SiempreEnElRecuerdo.xcodeproj
xcodebuild -project SiempreEnElRecuerdo.xcodeproj -scheme SiempreEnElRecuerdo -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO build

No se afirma que estos comandos hayan sido ejecutados en esta entrega.
