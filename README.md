# 🧅 Onion Save Bridge

[🇷🇺 Русский](#-русский) | [🇬🇧 English](#-english)

![Onion Save Bridge Interface](screenshot.png)

---

## 🇷🇺 Русский

**Onion Save Bridge** — портативная утилита для Windows, упрощающая перенос расшифрованных сохранений игр (преимущественно на движке Unreal Engine 4/5) между **PlayStation 5** и **ПК (Steam / Epic Games)**.

### ✨ Возможности
* **Автоопределение игры** по `Title ID` (`PPSAxxxxx`) из имени папки или файла `param.json`.
* **Умный поиск папок ПК** — автоматически находит актуальную директорию пользователя (`%LOCALAPPDATA%`, `SteamID` и т.д.).
* **Поддержка Drag-and-Drop** — папки с сейвами PS5 и ПК можно просто перетащить мышкой в окно программы.
* **Безопасность данных** — перед каждой перезаписью автоматически создаётся резервная копия текущих файлов в папку `SafetyBackups`.
* **Учёт структуры папок PS5** — при переносе `ПК → PS5` программа сама находит подпапку, где лежат оригинальные `.sav`-файлы дампа.
* **Открытая база игр (`games_db.json`)** — новые игры добавляются редактированием обычного JSON-файла без пересборки `.exe`.

### 🚀 Как пользоваться
> **Важно:** Утилита работает с **уже расшифрованными** сохранениями PS5 (полученными через GarlicTransfer, Apollo Save Tool или FTP). Сырые зашифрованные файлы напрямую с официальной USB-флешки PS5 не поддерживаются.

1. Скачайте актуальный архив во вкладке **Releases** и распакуйте его в любую папку (рядом с `OnionSaveBridge.exe` должны лежать `games_db.json` и `Chipollino.png`).
2. Запустите `OnionSaveBridge.exe`.
3. Перетащите папку с расшифрованным сейвом PS5 в поле **№2** (или выберите через кнопку).
4. Проверьте, что игра и папка ПК-сейвов определились верно, и нажмите **Конвертировать: PS5 → ПК** (или **ПК → PS5**).
5. *Совет для Steam:* Перед первым запуском перенесённого сейва временно отключите **Steam Cloud** для этой игры, чтобы облако не перезаписало локальные файлы старым прогрессом.

### 🤝 Как добавить новую игру в базу
Вы можете добавить поддержку новой игры самостоятельно или предложить её через **Pull Request** / **Issue**:
1. Откройте файл `games_db.json` в любом текстовом редакторе (или прямо на GitHub).
2. Добавьте новый блок по шаблону:
```json
{
  "id": "unique_game_id",
  "name": "Название игры",
  "ps5_title_ids": ["PPSA00000"],
  "pc_save_path": "%LOCALAPPDATA%\\GameFolder\\Saved\\SaveGames\\*",
  "save_extension": "*.sav",
  "notes": "Краткое примечание по совместимости или облачным сохранениям"
}
```

---

## 🇬🇧 English

**Onion Save Bridge** is a portable Windows utility for transferring decrypted game saves (primarily Unreal Engine 4/5 titles) between **PlayStation 5** and **PC (Steam / Epic Games)**.

### ✨ Features
* **Auto-Detection** via PS5 `Title ID` (`PPSAxxxxx`) from folder names or `param.json`.
* **Smart PC Path Resolution** — automatically locates the active user/SteamID save directory.
* **Drag-and-Drop Support** — simply drag your PS5 and PC save folders straight into the window.
* **Automatic Safety Backups** — backs up existing save files to `SafetyBackups` before overwriting anything.
* **Subfolder-Aware PS5 Injection** — automatically locates where original `.sav` files reside inside your decrypted PS5 save dump when converting `PC → PS5`.
* **Extensible JSON Database (`games_db.json`)** — add new games without recompiling the executable.

### 🚀 How to Use
> **Note:** This tool requires **decrypted** PS5 save dumps (obtained via GarlicTransfer, Apollo Save Tool, or FTP). Encrypted raw saves copied directly from an official PS5 USB drive are not supported.

1. Download the latest archive from **Releases** and extract all files into one folder (`OnionSaveBridge.exe`, `games_db.json`, and `Chipollino.png` must be kept together).
2. Run `OnionSaveBridge.exe`.
3. Drag and drop your decrypted PS5 save folder into **Field #2** (or use the browse button).
4. Verify the detected game and PC save path, then click **Конвертировать: PS5 → ПК** (`PS5 → PC`) or **ПК → PS5** (`PC → PS5`).
5. *Steam Tip:* Temporarily disable **Steam Cloud** for the game before launching it for the first time so your transferred save isn't overwritten by cloud data.

### 🤝 Contributing New Games
To add support for another game, edit `games_db.json` and open a **Pull Request** (or submit an **Issue** with the Title ID and PC save path):
```json
{
  "id": "unique_game_id",
  "name": "Game Title",
  "ps5_title_ids": ["PPSA00000"],
  "pc_save_path": "%LOCALAPPDATA%\\GameFolder\\Saved\\SaveGames\\*",
  "save_extension": "*.sav",
  "notes": "Compatibility notes"
}
```
