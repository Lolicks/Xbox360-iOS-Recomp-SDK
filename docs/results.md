# Проверка демонстрационного проекта

Исходный коммит приложения `656f02498e40d4534733decaefb29d31a19b8855`. На первом запуске QEMU отказал в отображении ELF. После переноса сегментов на адреса 0x110000, 0x120000 и 0x130000 повторная проверка прошла. Тест сравнивает все 32 байта результата. QEMU используется только на Linux.

| Проверка | Подтверждённый результат |
|---|---|
| [Установка](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51911789815) | [Пакеты Ubuntu](versions.tsv), Keystone 0.9.2, Capstone 5.0.6, Unicorn 2.1.4 |
| [Внешние инструменты](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51911793100) | Сборка XenonAnalyse, XenonRecomp и XenosRecomp, запуск Ghidra 12.2, ReXGlue 0.16.0, DXC 1.8, HLSL → SPIR-V → MSL |
| [Повторная сборка](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51912050550) | Кэш восстановлен по основному ключу, сборка инструментов прошла повторно |
| [Runtime](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51911799253) | ASan и UBSan, потоки, порядок байтов, память и обработка неизвестного сервиса |
| [Трансляция](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51912053688) | Синтетический ELF32 → секция PowerPC → C++ и карта адресов |
| [Сравнение](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51912026248) | Эталон QEMU 7400 и C++ совпали, результат 42, SIMD дал 16 байт со значением 7. GLSL прошёл через SPIR-V и MSL |
| [Аудит](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51911908656) | Проверки репозитория и actionlint прошли |
| [Debug](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51912175286) | Сборка с -O0 и DEBUG, сформированы IPA и dSYM |
| [Release](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51911908641) | Xcode 16.4, SDK 18.5, arm64, iOS 16+, библиотека Metal, проверка платформы Mach-O, отсутствия подписи и целостности IPA |

[Артефакт unsigned-ios](https://github.com/Lolicks/Xbox360-iOS-Recomp-SDK/actions/runs/51911908641/artifacts/17897203727) хранится 7 дней. После истечения срока запустите build-ios вручную. SHA-256 извлечённого Recomp.ipa для этой сборки совпал с журналом macOS.

```
a58316dd4dad90bd835fee69c1311d1c878b21bb0f28d800452d5d3024804a67
```

[Независимый обзор до запуска](audit.md) и [ограничения транслятора](../recompiler/README.md). Пакеты runner и Xcode могут обновляться. Установку через Sideloadly, кадр Metal, звук и управление на устройстве ещё предстоит проверить. Поддержка VMX128, реальных XEX и Xenos этой проверкой не установлена.
