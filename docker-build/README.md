# Локальная сборка ZMK через Docker

Запуск из этой директории:

```bash
./build.sh
```

Готовые файлы появятся в `build/`:

- `corne_dongle-nice_nano.uf2` — dongle с поддержкой ZMK Studio;
- `corne_left-nice_nano.uf2` — левая половинка;
- `corne_right-nice_nano.uf2` — правая половинка;
- `settings_reset-nice_nano.uf2` — очистка настроек и Bluetooth-привязок.

Docker-кеш хранится в `.workspace/`. Можно задать другой путь через переменную
`ZMK_WORKSPACE`.

## ZMK Studio

Нативное приложение: <https://zmk.studio/download>.

Studio настраивает раскладку непосредственно на dongle и не синхронизирует её с
`config/corne.keymap`. Для доступа к редактированию нажми `STUDIO_UNLOCK` на NUM-слое:
удерживай одновременно NAV и SYM, затем нажми физическую клавишу `Esc`.

После изменений через Studio новая раскладка из репозитория не применяется, пока в
Studio не выполнить **Restore Stock Settings**. Это действие удаляет раскладку,
сохранённую Studio на устройстве.
