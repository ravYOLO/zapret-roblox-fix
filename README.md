<div align="center">

# Zapret + Roblox CDN Fix

**Готовая сборка `zapret` со стратегией `ALT` для Discord, YouTube и стабильной загрузки текстур, аватарок, иконок и моделей в Roblox**

[![Download](https://img.shields.io/badge/Скачать-v1.1.1-brightgreen?style=for-the-badge&logo=github)](https://github.com/ravYOLO/zapret-roblox-fix/releases/latest)
![Platform](https://img.shields.io/badge/OS-Windows%2010%20%2F%2011-0078D6?style=for-the-badge&logo=windows)
![Strategy](https://img.shields.io/badge/Strategy-ALT-2ea44f?style=for-the-badge)
![License](https://img.shields.io/badge/License-MIT-blue?style=for-the-badge)

</div>

---

## Зачем эта сборка

Даже при включённом `zapret` в Roblox часто возникают две основные проблемы:
1. **Пустые аватары, иконки и 3D-модели не грузятся** — `tr.rbxcdn.com` не резолвится по DNS, а Akamai-узлы (`fts.rbxcdn.com`, `sc0..sc7`, `c0..c7`, `t0..t7`, `setup.rbxcdn.com`) зависают по таймауту.
2. **Ошибка «Нет подключения к интернету» / Connection Error / Error 277 при входе в режим, телепортах или выходе обратно в меню** — общие правила `zapret` отправляют ложные `QUIC/443` и `stun.bin` пакеты на `apis.roblox.com`/`rbxcdn.com` (вызывая сбросы и 300-секундные зависания запросов), а игровые UDP-порты `49152–65535` конфликтуют с правилом Discord (`50000–50100`) или остаются без обхода на серверах переполнения AWS Frankfurt.

### Что сделано в сборке
- Оставлена **одна проверенная стратегия** — [`general (ALT).bat`](./general%20%28ALT%29.bat), без лишних вариантов и сторонних прокси.
- **Изолирован TCP-трафик Roblox** в [`lists/list-roblox.txt`](./lists/list-roblox.txt): выделенный профиль `fake,multisplit` (`sni=web.vk.me`, `midsld,host`, `ts`) и полное исключение доменов Roblox из тяжёлых общих правил `QUIC/443`, `stun.bin` и `GameFilter`.
- **Выделен игровой UDP-профиль (`49152–65535`)** через [`lists/ipset-roblox.txt`](./lists/ipset-roblox.txt) и резервный [`lists/ipset-roblox-aws.txt`](./lists/ipset-roblox-aws.txt) (работает для входов и телепортов даже с выключенным `Game Filter`), а подсети Roblox исключены из правила Discord Voice (`50000–50100`).
- **Обновлён [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat)**: проверяет живые узлы **AWS CloudFront** сериями по 3 замера на каждый IP, отсеивает медленные/сбойные префиксы (`3.174.2.*`, `13.249.*`, `65.9.*`) и прописывает самые быстрые узлы в системный файл `hosts`.

> [!NOTE]
> В репозитории находятся только компоненты `zapret` и скрипты настройки Roblox CDN — без сторонних прокси, локальных логов и персональных данных.

---

## Быстрый старт

### Шаг 1. Скачивание и распаковка
1. Скачайте архив `zapret-roblox-fix-v1.1.1.zip` со страницы [**Releases**](https://github.com/ravYOLO/zapret-roblox-fix/releases/latest) (или нажмите **Code → Download ZIP**).
2. Нажмите правой кнопкой мыши по архиву → **Свойства** → поставьте галочку **«Разблокировать»** (если она есть) → **ОК**.
3. Распакуйте папку в путь **без кириллицы и пробелов** (например, `C:\zapret-roblox-fix`).

### Шаг 2. Запуск обхода и фикса Roblox
1. Запустите [`general (ALT).bat`](./general%20%28ALT%29.bat) и подтвердите права администратора (UAC). Окно можно свернуть — оно продолжит работать в фоне.
2. Если Roblox сейчас открыт — **полностью закройте его**.
3. Запустите [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat) и подтвердите права администратора (UAC).
4. Дождитесь проверки 32 доменов (~10–15 секунд) и надписи `[DONE]`.
5. Запустите Roblox.

> [!IMPORTANT]
> - Держите [`general (ALT).bat`](./general%20%28ALT%29.bat) запущенным во время игры (или установите его в автозапуск через `service.bat`).
> - Скрипт [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat) достаточно выполнить **один раз**. Повторно его нужно запускать только если со временем CloudFront сменит IP-адреса и ассеты снова начнут тормозить.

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
| [`general (ALT).bat`](./general%20%28ALT%29.bat) | Основная стратегия обхода (`winws.exe`) для Discord, YouTube и Roblox |
| [`fix-roblox-cdn.bat`](./fix-roblox-cdn.bat) | Автоподбор быстрых CloudFront IP для 32 CDN-доменов Roblox и запись в `hosts` |
| [`revert-roblox-cdn.bat`](./revert-roblox-cdn.bat) | Полный откат изменений из `hosts` и сброс DNS-кэша |
| [`service.bat`](./service.bat) | Установка/удаление службы автозапуска, диагностика, фильтры и тесты |
| [`lists/`](./lists) | Списки доменов и IP (`list-roblox.txt`, `ipset-roblox.txt`, `ipset-roblox-aws.txt`, `list-general.txt` и др.) |
| [`utils/fix-roblox-cdn.ps1`](./utils/fix-roblox-cdn.ps1) | PowerShell-скрипт проверки и маршрутизации Roblox CDN |
| [`bin/`](./bin) | Исполняемые файлы `winws.exe`, `WinDivert` и бинарные payload-ы |

---

## Частые вопросы и решение проблем

<details>
<summary><b>1. Включите Secure DNS (DoH) в Windows 11 / браузере</b></summary>

Рекомендуется включить зашифрованный DNS (`1.1.1.1` Cloudflare, `8.8.8.8` Google или `9.9.9.9` Quad9) в параметрах сети Windows 11 или в настройках браузера — это защищает DNS-запросы от подмены провайдером.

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
<summary><b>7. Как полностью откатить изменения</b></summary>

1. Запустите [`revert-roblox-cdn.bat`](./revert-roblox-cdn.bat) — он удалит блок `# >>> ROBLOX-CDN-FIX` из `hosts` и очистит кэш DNS (резервная копия исходного файла хранится как `hosts.bak-roblox`).
2. Если устанавливали службу автозапуска — откройте [`service.bat`](./service.bat) и выберите `2` (**Remove Services**).

</details>

---

## Благодарности и лицензия

- Оригинальный движок: [**bol-van/zapret**](https://github.com/bol-van/zapret) (MIT License)
- Базовая сборка и `service.bat`: [**Flowseal/zapret-discord-youtube**](https://github.com/Flowseal/zapret-discord-youtube) (MIT License)
- Сетевой драйвер: [**basil00/WinDivert**](https://github.com/basil00/WinDivert) (LGPLv3 / GPLv2)

Условия лицензирования приведены в [`LICENSE.txt`](./LICENSE.txt).
