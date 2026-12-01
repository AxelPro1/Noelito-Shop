<div align="center">

# 🛍️ Noelito Shop — E-Commerce Full-Stack (Flutter + Next.js + Supabase)

**Plataforma completa de comercio electrónico móvil y panel administrativo en tiempo real diseñada para ventas al detalle y por mayor en Bolivia (Bs.), pagos con QR Simple y envíos a los 9 departamentos.**

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Next.js](https://img.shields.io/badge/Next.js-App_Router-000000?style=for-the-badge&logo=next.js&logoColor=white)
![TypeScript](https://img.shields.io/badge/TypeScript-Strict-3178C6?style=for-the-badge&logo=typescript&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL_%2B_Realtime-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)
![Tailwind CSS](https://img.shields.io/badge/Tailwind_CSS-Dark_UI-06B6D4?style=for-the-badge&logo=tailwindcss&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-D4FF00?style=for-the-badge)

</div>

---

## Tabla de Contenidos

1. [Características Principales](#-características-principales)
2. [Capturas de Pantalla](#-capturas-de-pantalla)
3. [Stack Tecnológico](#-stack-tecnológico)
4. [Arquitectura y Estructura del Proyecto](#-arquitectura-y-estructura-del-proyecto)
5. [Requisitos Previos](#-requisitos-previos)
6. [Configuración de Base de Datos (Supabase)](#-configuración-de-base-de-datos-supabase)
7. [Variables de Entorno](#-variables-de-entorno)
8. [Instalación y Ejecución Local](#-instalación-y-ejecución-local)
9. [Configuración de Google Sign-In (Android)](#-configuración-de-google-sign-in-android)
10. [Compilación Release con R8 y Google Play Store](#-compilación-release-con-r8-y-google-play-store)
11. [Seguridad antes de Subir a GitHub](#-seguridad-antes-de-subir-a-github)
12. [Contribución y Licencia](#-contribución-y-licencia)

---

## ✨ Características Principales

### 📱 Aplicación Móvil (Flutter — Android)
* **Catálogo dinámico en vivo:** Productos organizados por categorías, tallas, galería multimedia y variantes de color personalizables.
* **Precios escalonados en Bolivianos (`Bs.`):** Soporte nativo para precio tachado, detalle (`1+`), lote (`3+`) y mayorista (`6+`).
* **Checkout con QR Simple (Bolivia):** Muestra el QR bancario activo configurado desde el panel y permite adjuntar la foto del comprobante de transferencia.
* **Envíos nacionales (9 departamentos):** Selección de departamento de envío, recojo en sucursal y contacto directo por WhatsApp.
* **Seguimiento en tiempo real:** El cliente visualiza cambios de estado (`Pendiente`, `Observado`, `Verificado`, `Enviado`, `Entregado`, `Rechazado`) junto con las notas del administrador al instante.
* **Autenticación y Onboarding dinámico:** Inicio de sesión con Google OAuth 2.0 (y modo invitado) + carrusel de bienvenida administrable desde Supabase.

### 🖥️ Admin Studio (Next.js + TypeScript)
* **Sincronización bidireccional Realtime:** Escucha cambios en vivo sobre productos, órdenes, ítems, categorías, códigos QR, Hero y Onboarding.
* **KPIs ejecutivos (hora Bolivia `America/La_Paz`):** Ventas verificadas filtrables por *Hoy*, *Este mes* y *Acumulado*, ticket promedio, monto pendiente de verificación, valor de inventario y alertas automáticas de stock bajo ($\le 5$ uds) o agotado.
* **Analítica integrada:** Gráfica de ingresos diarios de los últimos 7 días y desglose porcentual de ventas verificadas por departamento.
* **Alerta sonora activable:** Notificación generada con Web Audio API (sin archivos MP3 externos) cuando ingresa una nueva orden QR.
* **Gestión de Inventario modular:**
  * Secciones independientes y plegables por categoría.
  * Cambio entre vista **Tarjetas** y **Tabla compacta**.
  * Control rápido de stock (`-` / `+`), interruptor **Activo / Oculto** (preserva historial de pedidos) y editor visual de variantes de color.
* **Gestión de Órdenes QR:**
  * Visor ampliado de comprobantes, copiado en 1 clic de código de orden y referencia bancaria, y enlace directo a WhatsApp prellenado.
  * Flujo guiado por etapa (`Verificar` → `Marcar Enviado` → `Marcar Entregado`), notas rápidas para observar/rechazar y **borrado seguro exclusivo para órdenes rechazadas** mediante RPC atómica.
* **Protección contra borrados accidentales:** Modal de confirmación global para toda acción destructiva.

---

## 📸 Capturas de Pantalla

> Crea una carpeta `docs/screenshots/` en la raíz del proyecto y reemplaza las rutas de ejemplo con tus capturas reales.

| Panel Admin — Inventario por Categorías | Panel Admin — Órdenes QR y Analítica | App Móvil — Catálogo y Checkout QR |
| :---: | :---: | :---: |
| ![Inventario](docs/screenshots/admin-products.png) | ![Órdenes QR](docs/screenshots/admin-orders.png) | ![App Móvil](docs/screenshots/mobile-app.png) |

---

## 🛠️ Stack Tecnológico

| Capa | Tecnología | Uso Principal |
| :--- | :--- | :--- |
| **App Móvil** | Flutter & Dart | Interfaz Android, carrito mayorista, Google Sign-In, subida de comprobantes |
| **Admin Web** | Next.js (App Router), React, TypeScript | Dashboard administrativo modular |
| **Estilos & UI** | Tailwind CSS, Lucide Icons | Diseño oscuro de alto contraste (`#08090C` / `#D4FF00`) |
| **Backend & DB** | Supabase (PostgreSQL) | Tablas relacionales, RLS, funciones RPC atómicas y Realtime |
| **Almacenamiento** | Supabase Storage (`store-media`) | Fotos de productos, QRs bancarios, banners Hero, onboarding y comprobantes |
| **Compilación Android** | Gradle Kotlin DSL + R8/ProGuard | Minificación, reducción de recursos y generación de `.aab` para Play Store |

---

## 📂 Arquitectura y Estructura del Proyecto

> Ajusta los nombres de las carpetas raíz si mantienes la app Flutter y el Admin Web en repositorios separados.

```text
noelito-shop/
├── mobile/                              # Aplicación Android (Flutter)
│   ├── android/
│   │   ├── app/
│   │   │   ├── build.gradle.kts         # Firma release + R8/ProGuard
│   │   │   └── proguard-rules.pro       # Reglas para Flutter, Google Sign-In y TLS
│   │   └── key.properties               # (NO SUBIR A GIT) Credenciales de keystore
│   ├── lib/                             # Código fuente Dart
│   └── pubspec.yaml
│
├── admin-web/                           # Panel Administrativo (Next.js)
│   ├── src/
│   │   ├── components/
│   │   │   ├── AdminDashboard.tsx       # Orquestador principal, Realtime y KPIs
│   │   │   └── admin/
│   │   │       ├── types.ts             # Tipos estrictos, constantes y helpers
│   │   │       ├── ConfirmModal.tsx     # Modal de confirmación global
│   │   │       ├── SalesAnalytics.tsx   # Gráfica 7 días + ventas por departamento
│   │   │       ├── ProductsTab.tsx      # Categorías separadas, tabla/tarjetas y colores
│   │   │       ├── OrdersTab.tsx        # Flujo QR, WhatsApp, copiado 1 clic y borrado RPC
│   │   │       ├── CategoriesTab.tsx    # CRUD de categorías
│   │   │       ├── QrTab.tsx            # Gestión de códigos QR Simple activos
│   │   │       ├── HeroTab.tsx          # Banners del Hero principal
│   │   │       └── OnboardingTab.tsx    # Carrusel de pantalla de bienvenida
│   │   ├── lib/supabase/                # Clientes Supabase (browser/server)
│   │   └── types/database.ts            # Definiciones de esquema PostgreSQL
│   └── package.json
│
├── supabase/
│   └── migrations/                      # Scripts SQL de tablas, RLS y RPCs
└── README.md
```

---

## 📋 Requisitos Previos

* **Node.js** `>= 20.x` y `npm` / `pnpm`
* **Flutter SDK** `>= 3.24` y **Dart** `>= 3.5`
* **Java JDK 17** y **Android SDK** (para compilar `.apk` / `.aab`)
* Cuenta en [Supabase](https://supabase.com/) (plan gratuito compatible)
* Proyecto en [Google Cloud Console](https://console.cloud.google.com/) (para Google Sign-In OAuth 2.0)

---

## 🗄️ Configuración de Base de Datos (Supabase)

1. Crea un proyecto nuevo en **Supabase Dashboard**.
2. Crea un bucket público en **Storage** llamado **`store-media`** con políticas de lectura pública y escritura restringida a usuarios autenticados/administradores (organizado en carpetas `products/`, `qr/`, `hero/` y `onboarding/`).
3. Asegúrate de habilitar **Supabase Realtime** en **Database → Replication** para las tablas:
   `products`, `categories`, `orders`, `order_items`, `payment_qr_codes`, `hero_slides` y `onboarding_slides`.
4. Ejecuta las siguientes migraciones en **SQL Editor** para activar visibilidad de productos y el borrado atómico de órdenes rechazadas:

```sql
-- 1. Visibilidad de productos sin perder historial de pedidos
alter table public.products
add column if not exists is_active boolean not null default true;

create index if not exists idx_products_is_active
on public.products(is_active);

-- 2. Función RPC atómica: permite borrar ÚNICAMENTE órdenes rechazadas por un admin
create or replace function public.admin_delete_rejected_order(
  p_order_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_is_admin boolean;
  v_order public.orders;
begin
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid())
      and role = 'admin'
  ) into v_is_admin;

  if not v_is_admin then
    raise exception 'No autorizado para eliminar órdenes.';
  end if;

  select *
  into v_order
  from public.orders
  where id = p_order_id
  for update;

  if not found then
    raise exception 'La orden no existe o ya fue eliminada.';
  end if;

  if v_order.status <> 'rejected' then
    raise exception 'Solo se pueden borrar órdenes con estado "rejected" (estado actual: %).', v_order.status;
  end if;

  delete from public.order_items
  where order_id = p_order_id;

  delete from public.orders
  where id = p_order_id;

  return to_jsonb(v_order);
end;
$$;

revoke all on function public.admin_delete_rejected_order(uuid) from public;
grant execute on function public.admin_delete_rejected_order(uuid) to authenticated;
```

> **Nota sobre RLS:** Nunca expongas la clave `service_role` en la app de Flutter ni en variables `NEXT_PUBLIC_*`. Toda operación privilegiada debe validarse mediante políticas RLS o funciones RPC que verifiquen `public.profiles.role = 'admin'`.

---

## 🔐 Variables de Entorno

### 1. Panel Administrativo (`admin-web/.env.local`)

Crea un archivo `.env.local` basado en este esquema:

```env
NEXT_PUBLIC_SUPABASE_URL=[https://tu-proyecto.supabase.co](https://tu-proyecto.supabase.co)
NEXT_PUBLIC_SUPABASE_ANON_KEY=tu_supabase_anon_key
```

### 2. App Móvil (`mobile/.env` o `--dart-define`)

```env
SUPABASE_URL=[https://tu-proyecto.supabase.co](https://tu-proyecto.supabase.co)
SUPABASE_ANON_KEY=tu_supabase_anon_key
GOOGLE_WEB_CLIENT_ID=tu_web_client_id.apps.googleusercontent.com
```

---

## 🚀 Instalación y Ejecución Local

### Clonar el repositorio

```bash
git clone [https://github.com/](https://github.com/)<tu-usuario>/<tu-repositorio>.git
cd <tu-repositorio>
```

### Ejecutar el Admin Studio (Next.js)

```bash
cd admin-web
npm install
npm run dev
```

Abre [http://localhost:3000](http://localhost:3000) e inicia sesión con una cuenta registrada en `public.profiles` con `role = 'admin'`.

### Ejecutar la App Móvil (Flutter)

```bash
cd mobile
flutter pub get
flutter run
```

---

## 🔑 Configuración de Google Sign-In (Android)

Para que **Google Sign-In + Supabase Auth** funcione en desarrollo, APK release local y Google Play Store:

1. En **Google Cloud Console → APIs y servicios → Credenciales**:
   * Crea un **ID de cliente de OAuth tipo Aplicación web** y copia su Client ID.
   * Pégalo como `serverClientId` en Flutter y en **Supabase Dashboard → Authentication → Providers → Google**.
2. Crea **IDs de cliente de OAuth tipo Android** con tu `applicationId` (por defecto `com.noelitoshop.app`) para cada certificado:
   * **Debug local:** SHA-1 de `~/.android/debug.keystore`.
   * **Release local (APK):** SHA-1 de tu keystore de producción (`upload-keystore.jks`).
   * **Google Play Store:** SHA-1 del *Certificado de la clave de firma de la app* obtenido en **Play Console → Integridad de la app → Firma de apps de Google Play**.

Para obtener el SHA-1 de tu keystore local:

```bash
keytool -list -v -keystore android/app/upload-keystore.jks -alias upload
```

---

## 📦 Compilación Release con R8 y Google Play Store

### 1. Configurar firma de producción

Crea el archivo `mobile/android/key.properties` (ignorado por Git):

```properties
storePassword=TU_STORE_PASSWORD
keyPassword=TU_KEY_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

### 2. Compilar App Bundle (`.aab`) con R8 y mapa de desofuscación

```bash
cd mobile
flutter clean
flutter pub get
flutter build appbundle --release
```

El paquete listo para **Google Play Console** se genera en:
`build/app/outputs/bundle/release/app-release.aab` *(con `proguard.map` incrustado y `mapping.txt` en `build/app/outputs/mapping/release/`)*.

### 3. Probar APK release firmado en dispositivo físico

```bash
flutter build apk --release
flutter install --release
```

> Si tenías instalada una versión `debug` con el mismo `applicationId`, desinstálala antes (`adb uninstall com.noelitoshop.app`) para evitar el error `INSTALL_FAILED_UPDATE_INCOMPATIBLE`.

---

## 🛡️ Seguridad antes de Subir a GitHub

Antes de ejecutar `git push`, verifica que tu `.gitignore` bloquee todos los secretos y llaves de firma:

```gitignore
# Variables de entorno
.env
.env.local
.env.*.local

# Llaves de firma Android
**/android/key.properties
**/*.jks
**/*.keystore

# Compilaciones y dependencias
node_modules/
.next/
build/
.dart_tool/
```

---

## 🤝 Contribución y Licencia

Las contribuciones, reportes de errores y mejoras son bienvenidos:

1. Haz un **Fork** del proyecto.
2. Crea una rama descriptiva (`git checkout -b feat/nueva-funcionalidad`).
3. Haz commit de tus cambios (`git commit -m "feat: agregar nueva funcionalidad"`).
4. Sube tu rama (`git push origin feat/nueva-funcionalidad`) y abre un **Pull Request**.

Distribuido bajo la licencia **MIT**. Consulta el archivo `LICENSE` para más detalles.