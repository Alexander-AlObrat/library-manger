# مكتبتي الشخصية | Personal Library Manager

> **تطبيق سطح مكتب وهاتف (Windows & Android) لإدارة المكتبة الشخصية للألعاب والأنمي بخصوصية وتشفير كامل.**

[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Android-blue.svg)](#)
[![Framework](https://img.shields.io/badge/Flutter-3.x%20%7C%20Dart%203-02569B.svg)](#)
[![Security](https://img.shields.io/badge/Encryption-AES--256--GCM-green.svg)](#)
[![License](https://img.shields.io/badge/License-All%20Rights%20Reserved-red.svg)](./LICENSE)

---

## 🔒 تنبيه حقوق الملكية الفكرية | Copyright Notice

**جميع الحقوق محفوظة © 2026.**  
تم نشر هذا المستودع بشكل عام **لغرض العرض المهني وإثبات الخبرة البرمجية (Portfolio Showcase) فقط**.  
لا يُعد هذا المشروع مفتوح المصدر؛ **يُمنع منعاً باتاً** نسخ الكود أو تعديله أو إعادة توزيعه أو استخدامه تجارياً أو شخصياً أو نسبته لغير صاحبه دون إذن خطي مسبق. راجع ملف [`LICENSE`](./LICENSE).

> **All Rights Reserved.** This repository is published strictly as a portfolio showcase. No license is granted to copy, modify, distribute, or use this code without explicit written permission.

---

## ✨ المميزات الرئيسية (Key Features)

### 1. إدارة الألعاب والأنمي (Media Management)
- **فصل تام للمكتبات:** واجهة مستقلة للألعاب وأخرى للأنمي مع بحث فوري (بالاسم والتصنيف) وفلاتر متعددة وترتيب متقدم.
- **استخراج تلقائي للبيانات (Smart Filename Parser):** تحليل مسار الملف أو المجلد لاستخراج اسم اللعبة وإصدارها، أو اسم الأنمي ورقم الجزء والفصل والسنة (يدعم العربية والإنجليزية).
- **إدارة الإصدارات والأجزاء:**
  - **الألعاب:** دعم إضافة عدة إصدارات مع تاريخ التحديث، بالإضافة إلى معرض صور إضافي للمحتوى.
  - **الأنمي:** دعم إضافة عدة أجزاء مع تحديد الفصل والسنة (مثال: شتاء 2026).
- **تقييم وتصنيف متكامل:** تقييم شخصي (من 10)، نبذة، تعليق شخصي، وتصنيفات متعددة مع عزل تصنيفات البالغين (+18) وإخفائها افتراضياً.
- **حماية من التعديل العرضي:** صفحة العرض للـقراءة فقط، ولا يتم التعديل إلا عبر زر مخصص مع نافذة تأكيد.

### 2. التشغيل والربط مع الملفات (Media Playback & File Linking)
- **ربط مباشر بالملفات:** فتح مجلد اللعبة أو ملف التشغيل مباشرة من صفحة العنصر.
- **مشغّل فيديو مدمج (Built-in Player):** تصفح حلقات الأنمي وتشغيلها داخل التطبيق عبر `media_kit` (`libmpv`) مع قائمة تشغيل، أو التحويل للمشغّل الخارجي المفضل من الإعدادات.

### 3. الأمان والخصوصية والتشفير (Security & Encryption)
- **قفل التطبيق:** حماية بكلمة مرور أو المصادقة الحيوية (البصمة عبر `local_auth`).
- **مفتاح استرداد مشفر (`.rkey`):** إمكانية إنشاء وتنزيل مفتاح استرداد احتياطي مشفر؛ وعند استخدامه يُفرض تغيير كلمة المرور فوراً.
- **تشفير قوي:** تشفير النسخ الاحتياطية ومفاتيح الاسترداد بخوارزمية **AES-256-GCM** مع اشتقاق المفاتيح عبر **PBKDF2-HMAC-SHA256** (100,000 تكرار).

### 4. النسخ الاحتياطي والمزامنة (Encrypted Backup & Cloud Sync)
- **نسخ احتياطي محلي مشفر (`.vault`):** تصدير واستيراد كامل قاعدة البيانات والصور المرفقة بصيغة مضغوطة ومشفرة.
- **مزامنة Google Drive:** رفع واستعادة النسخ المشفرة عبر **OAuth2 PKCE** (Loopback Redirect) دون تخزين أي مفاتيح سرية داخل الكود المصدري.

### 5. تجربة المستخدم (UX & UI)
- واجهة عربية كاملة (**RTL**) بتصميم **Material 3** تدعم الوضع الداكن والفاتح وتلقائي النظام.
- **شاشة تحميل (Splash Screen)** تعرض معلومات وإصدار التطبيق (وتُعرض أيضاً في الإعدادات).
- **واجهات هيكلية (Skeleton Loaders)** متحركة أثناء تحميل البيانات.

---

## 🏗️ البنية المعمارية (Architecture)

يتبع المشروع نمط **Layered Architecture** واضح لفصل المسؤوليات:

```text
lib/
├── main.dart                         # نقطة الدخول وتهيئة media_kit
├── app.dart                          # إدارة دورة حياة التطبيق (Splash → Lock → Home)
├── domain/                           # طبقة النماذج والمنطق الأساسي
│   ├── models/                       # كيانات البيانات (LibraryItem, GameVersion, AnimePart...)
│   └── utils/                        # FilenameParser لتحليل أسماء الملفات والمجلدات
├── data/                             # طبقة البيانات والخدمات
│   ├── services/                     # SQLite (FFI), Crypto, Security, Backup, Drive, Scanner
│   └── repositories/                 # LibraryRepository, SettingsRepository
└── ui/                               # طبقة العرض (ViewModels + Views)
    ├── core/                         # الثيمات، الثوابت، Skeleton Loaders
    └── features/                     # Splash, Lock, Home, Library, Form, Detail, Player, Settings
```

---

## 🛠️ التقنيات والحزم المستخدمة (Tech Stack)

| المجال | التقنية / الحزمة |
|---|---|
| **الإطار واللغة** | Flutter 3 & Dart 3 |
| **قاعدة البيانات** | `sqflite` + `sqflite_common_ffi` (Windows & Android) |
| **التشفير والأمان** | `cryptography` (AES-256-GCM, PBKDF2), `flutter_secure_storage`, `local_auth` |
| **تشغيل الفيديو** | `media_kit`, `media_kit_video`, `media_kit_libs_video` |
| **إدارة الملفات** | `file_picker`, `open_filex`, `path_provider` |
| **السحابة والشبكة** | `http`, `url_launcher` (Google Drive REST v3 + OAuth2 PKCE) |

---

## 🧪 الاختبارات والتحقق (Tests & Verification)

يتضمن المشروع اختبارات وحدة وواجهة في مجلد [`test/`](./test):
- `filename_parser_test.dart` — التحقق من استخراج أسماء الألعاب والأنمي والإصدارات والفصول.
- `crypto_security_test.dart` — التحقق من التشفير/فك التشفير، قفل كلمة المرور، ومفتاح الاسترداد.
- `widget_test.dart` — التحقق من شاشة البداية وهياكل التحميل.
