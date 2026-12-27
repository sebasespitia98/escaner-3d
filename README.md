# Escáner 3D

App para iPhone Pro que escanea objetos con la cámara y el LiDAR, crea el modelo 3D en el propio teléfono y lo exporta en USDZ.

## Compilar

GitHub Actions compila la app en cada cambio a `main` (flujo **Compilar app**) y deja `Escaner3D.ipa`, sin firmar, en los artefactos de la ejecución.

## Instalar desde Windows

1. Descarga y descomprime el artefacto `Escaner3D`.
2. Conecta el iPhone por USB, abre Sideloadly y arrastra `Escaner3D.ipa`.
3. Firma con tu Apple ID. Con una cuenta gratuita hay que repetirlo cada 7 días.
4. En el iPhone activa el modo de desarrollador (Ajustes > Privacidad y seguridad) y confía en tu cuenta (Ajustes > General > VPN y gestión de dispositivos).

Requiere iOS 18 o posterior y un iPhone con LiDAR.
