<div align="center">

# Zapret + Roblox CDN & RKN Fix

**Готовая сборка `zapret` (`ALT`) для обхода блокировок РКН в России: Roblox (белые аватары, текстуры, Error 277 и вылеты при переходе в меню), Discord, YouTube, Instagram, X (Twitter), Facebook, SoundCloud, Speedtest, Viber, Proton и др.**

[![Download](https://img.shields.io/badge/Скачать-v1.2.0-brightgreen?style=for-the-badge&logo=github)](https://github.com/ravYOLO/zapret-roblox-fix/releases/latest)
![Platform](https://img.shields.io/badge/OS-Windows%2010%20%2F%2011-0078D6?style=for-the-badge&logo=windows)
![Strategy](https://img.shields.io/badge/Strategy-ALT-2ea44f?style=for-the-badge)
[![Stars](https://img.shields.io/github/stars/ravYOLO/zapret-roblox-fix?style=for-the-badge&color=yellow)](https://github.com/ravYOLO/zapret-roblox-fix/stargazers)
![License](https://img.shields.io/badge/License-MIT-blue?style=for-the-badge)

> **English summary:** Pre-configured Windows `zapret` (`ALT`) bundle that fixes Roblox white avatars, missing textures/models, Error 277 (`AckTimeout`), and "No Internet Connection" disconnects on game exit/place teleport via isolated TCP/UDP rules and automated AWS CloudFront `hosts` routing, while bypassing ISP DPI blocks for Discord, YouTube, Instagram, X, Facebook, SoundCloud, Speedtest, and more.

</div>

---

## Что работает из коробки

| Категория | Сервисы | Что исправлено |
| :--- | :--- | :--- |
| **Roblox** | `roblox.com`, `*.rbxcdn.com`, `clientsettings`, игровые UDP `49152–65535` + AWS Frankfurt | Белые аватары и пустые иконки, Error 277 при телепорте, «Нет подключения к интернету» при выходе в меню |
| **Видео и голосовая связь** | **YouTube**, **Discord** (чат, медиа, голос `19294–19344` / `50000–50100`) | 4K-видео без буферизации, стабильный голосовой чат и превью без конфликта с Roblox |
| **Соцсети и мессенджеры** | **Instagram**, **Facebook**, **Threads**, **X (Twitter)**, **WhatsApp**\*, **Viber**, **Signal**, **Snapchat**, **LinkedIn**, **Telegram Web**\* | Автоматический обход DPI для сайтов, лент и медиафайлов |
| **Музыка, книги и прочее** | **SoundCloud**, **Speedtest (Ookla)**, **Proton**, **Medium**, **Patreon**, **Chess.com**, **Rutracker**, **Rutor**, **Flibusta**, **Ficbook**, **Shikimori**, **AniLibria**, **Archive.org**, **Tor**, **DoH DNS** | Добавлены в [`lists/list-general.txt`](./lists/list-general.txt); популярные сервисы РФ, Steam и Twitch безопасно оставлены в [`lists/list-exclude.txt`](./lists/list-exclude.txt) |

> \* **Важно про WhatsApp, Facebook и Telegram:**
> - На части провайдеров подмена/блокировка идёт уже на уровне обычного DNS (`UDP/53`) — включите **Secure DNS (DoH: `1.1.1.1` или `8.8.8.8`)** в Windows 11 или браузере (сами DoH-серверы уже разблокируются сборкой).
> - Если провайдер полностью блокирует **IP-адреса** Telegram (пакеты не доходят на этапе TCP SYN), один `zapret` без прокси не сможет их открыть — используйте официальный десктопный прокси/VPN отдельно, а для всех DPI-блокировок достаточно только этой сборки.

---

## Зачем эта сборка (отличия от обычного `zapret`)

Даже при включённом `zapret-discord-youtube` в Roblox часто остаются две проблемы:
1. **Пустые аватары, иконки и 3D-модели не грузятся** — `tr.rbxcdn.com` возвращает пустой DNS-ответ у провайдеров РФ, а Akamai-узлы (`fts.rbxcdn.com`, `sc0..sc7`, `c0..c7`, `t0..t7`, `setup.rbxcdn.com`) зависают по таймауту.
2. **Ошибка «Нет подключения к интернету» / Connection Error / Error 277 при входе в режим, телепортах или выходе обратно в меню** — общие правила `zapret` отправляют ложные `QUIC/443` и `stun.bin` пакеты на `apis.roblox.com`/`rbxcdn.com` (вызывая сбросы и 300-секундные зависания запросов), а игровые UDP-порты `49152–65535` конфликтуют с правилом Discord (`50000–50100`) или остаются без обхода на серверах переполнения AWS Frankfurt.

### Что реализовано
- **Одна готовая стратегия [`general (ALT).bat`](./general%20%28ALT%29.bat)** — без перебора десятков `.bat`, без сторонних прокси и без персональных данных.
- **Изолированный профиль Roblox TCP** ([`lists/list-roblox.txt`](./lists/list-roblox.txt)): отдельная стратегия `fake,multisplit` (`sni=web.vk.me`, `midsld,host`, `ts`) — исключены ложные `QUIC/443` и `stun.bin` на API и меню Roblox.
- **Выделенный игровой UDP-профиль (`49152–65535`)** ([`lists/ipset-roblox.txt`](./lists/ipset-roblox.txt) + резерв AWS Frankfurt [`lists/ipset-roblox-aws.txt`](./lists/ipset-roblox-aws.txt)): работает для входов и телепортов **даже с выключенным `Game Filter`**, а подсети Roblox исключены из Discord Voice (`50000–50100`).
- **Умный подбор CDN [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat)**: собирает общий пул быстрых **AWS CloudFront** узлов для 32 доменов Roblox, тестирует каждый IP сериями по 3 замера, отсеивает медленные/сбойные префиксы (`3.174.2.*`, `13.249.*`, `65.9.*`) и прописывает самые быстрые в `hosts`.
- **Полный набор обходов РКН** в [`lists/list-general.txt`](./lists/list-general.txt) и [`lists/list-google.txt`](./lists/list-google.txt) без конфликтов со Steam, Twitch, банками и российскими сайтами.

---

## Быстрый старт

### Шаг 1. Скачивание и распаковка
1. Скачайте архив `zapret-roblox-fix-v1.2.0.zip` со страницы [**Releases**](https://github.com/ravYOLO/zapret-roblox-fix/releases/latest) (или нажмите **Code → Download ZIP**).
2. Нажмите правой кнопкой мыши по архиву → **Свойства** → поставьте галочку **«Разблокировать»** (если она есть) → **ОК**.
3. Распакуйте папку в путь **без кириллицы и пробелов** (например, `C:\zapret-roblox-fix`).

### Шаг 2. Запуск обхода и фикса Roblox
1. Запустите [`general (ALT).bat`](./general%20%28ALT%29.bat) и подтвердите права администратора (UAC). Окно можно свернуть — оно продолжит работать в фоне.
2. Если Roblox сейчас открыт — **полностью закройте его** (включая иконку в трее).
3. Запустите [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat) и подтвердите права администратора (UAC).
4. Дождитесь проверки 32 доменов (~15–25 секунд) и надписи `[DONE]`.
5. Запустите Roblox — иконки, текстуры, переходы между плейсами, Discord, YouTube и остальные сервисы работают.

> [!IMPORTANT]
> - Держите [`general (ALT).bat`](./general%20%28ALT%29.bat) запущенным во время игры (или установите его в автозапуск через `service.bat`).
> - Скрипт [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat) достаточно выполнить **один раз**. Повторно запускайте его только после крупных обновлений или если со временем CloudFront сменит IP-адреса.

---

## Автозапуск (служба Windows)

Чтобы не запускать `general (ALT).bat` вручную после каждой перезагрузки ПК:

1. Запустите [`service.bat`](./service.bat) от имени администратора.
2. Введите `1` (**Install Service**).
3. Выберите `1` (`general (ALT).bat`).
4. Чтобы удалить службу позже — откройте [`service.bat`](./service.bat) и выберите `2` (**Remove Services**).

---

## Состав сборки

| Файл / папка | Назначение |
| :--- | :--- |
| [`general (ALT).bat`](./general%20%28ALT%29.bat) | Основная стратегия обхода (`winws.exe`) для Roblox, Discord, YouTube и сервисов под блокировкой РКН |
| [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat) | Автоподбор быстрых CloudFront IP для 32 CDN-доменов Roblox и запись в `hosts` |
| [`revert-roblox-cdn.bat`](./revert-roblox-cdn.bat) | Полный откат изменений из `hosts` и сброс DNS-кэша |
| [`service.bat`](./service.bat) | Установка/удаление службы автозапуска, диагностика, фильтры и тесты |
| [`lists/`](./lists) | Списки доменов и подсетей (`list-roblox.txt`, `ipset-roblox.txt`, `ipset-roblox-aws.txt`, `list-general.txt`, `list-exclude.txt` и др.) |
| [`utils/fix-roblox-cdn.ps1`](./utils/fix-roblox-cdn.ps1) | PowerShell-скрипт проверки и маршрутизации Roblox CDN |
| [`bin/`](./bin) | Исполняемые файлы `winws.exe`, `WinDivert` и бинарные payload-ы |

---

## Частые вопросы и решение проблем

<details>
<summary><b>1. Включите Secure DNS (DoH) в Windows 11 / браузере</b></summary>

Рекомендуется включить зашифрованный DNS (`1.1.1.1` Cloudflare, `8.8.8.8` Google или `9.9.9.9` Quad9) в параметрах сети Windows 11 или в настройках браузера — это защищает DNS-запросы от подмены провайдером (критично для `facebook.com`, `whatsapp.com` и части заблокированных сайтов).

</details>

<details>
<summary><b>2. Ошибка «No healthy CloudFront endpoints resolved» при запуске fix-roblox-cdn.bat</b></summary>

Убедитесь, что перед запуском [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat) уже запущен [`general (ALT).bat`](./general%20%28ALT%29.bat) — на некоторых провайдерах CloudFront не открывается без активного `winws.exe`.

</details>

<details>
<summary><b>3. Голосовой чат Discord бесконечно подключается</b></summary>

Запустите [`service.bat`](./service.bat) → выберите `8` (**Update Hosts File**) и добавьте предложенные строки из открывшегося блокнота в `C:\Windows\System32\drivers\etc\hosts`. Скрипт [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat) управляет только своим блоком (`# >>> ROBLOX-CDN-FIX START ... END`) и не затрагивает остальные записи.

</details>

<details>
<summary><b>4. Антивирус реагирует на WinDivert</b></summary>

`WinDivert64.sys` — официальный подписанный драйвер перехвата сетевых пакетов, необходимый для работы `zapret`. Некоторые антивирусы отмечают его как потенциально нежелательное ПО (PUA). При необходимости добавьте папку со сборкой в исключения антивируса.

</details>

<details>
<summary><b>5. Конфликт с Fortnite / Easy Anti-Cheat</b></summary>

Easy Anti-Cheat блокирует драйвер `WinDivert`. Перед запуском `general (ALT).bat` закройте игру с EAC; домены Epic Games и EAC уже добавлены в [`lists/list-exclude-user.txt`](./lists/list-exclude-user.txt).

</details>

<details>
<summary><b>6. Конфликт с Radmin VPN / другими VPN при переходе между режимами</b></summary>

Активные виртуальные адаптеры (например, **Radmin VPN** или фоновые VPN-клиенты с высоким приоритетом маршрута) иногда перехватывают DNS/IPv6-запросы или ломают возврат в меню Roblox. На время игры отключайте сторонние VPN или повышайте метрику виртуального адаптера выше основного подключения, а также включайте Secure DNS (DoH).

</details>

<details>
<summary><b>7. Как добавить ещё один сайт или откатить все изменения</b></summary>

- **Добавить свой сайт:** допишите домен с новой строки в [`lists/list-general-user.txt`](./lists/list-general-user.txt). Если нужный сайт перестал открываться из-за обхода — добавьте его в [`lists/list-exclude-user.txt`](./lists/list-exclude-user.txt).
- **Полный откат:** запустите [`revert-roblox-cdn.bat`](./revert-roblox-cdn.bat) (удалит блок из `hosts` и очистит кэш DNS; резервная копия исходного файла хранится как `hosts.bak-roblox`). Если устанавливали службу автозапуска — откройте [`service.bat`](./service.bat) и выберите `2` (**Remove Services**).

</details>

---

## Поддержать проект

Если сборка помогла вернуть Roblox, Discord, YouTube и другие сервисы — поставьте **Star (⭐)** в правом верхнем углу репозитория и поделитесь ссылкой с друзьями: это помогает проекту быстрее появляться в поиске GitHub. Новые домены или вопросы можно предлагать во вкладке [**Issues**](https://github.com/ravYOLO/zapret-roblox-fix/issues) или [**Discussions**](https://github.com/ravYOLO/zapret-roblox-fix/discussions).

## Благодарности и лицензия

- Оригинальный движок: [**bol-van/zapret**](https://github.com/bol-van/zapret) (MIT License)
- Базовая сборка и `service.bat`: [**Flowseal/zapret-discord-youtube**](https://github.com/Flowseal/zapret-discord-youtube) (MIT License)
- Сетевой драйвер: [**basil00/WinDivert**](https://github.com/basil00/WinDivert) (LGPLv3 / GPLv2)

Условия лицензирования приведены в [`LICENSE.txt`](./LICENSE.txt).
