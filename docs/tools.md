# Инструменты Linux

Сборки запускаются через GitHub Actions на ubuntu-24.04 x64. Задания изолированы. Для использования установленных программ добавляйте шаги в то же задание после соответствующего скрипта.

* bootstrap вызывает tools/install.sh. Устанавливает LLVM, Clang и LLD 18, GNU binutils для PowerPC, QEMU user, CMake, Ninja, ccache, Git LFS, glslang, SPIRV-Tools и SPIRV-Cross. Точные сборки пакетов Ubuntu зависят от зеркала, сохраняются в versions.tsv. Для профилирования можно использовать clang-18 с -fprofile-instr-generate и llvm-profdata-18, для диагностики памяти — -fsanitize=address,undefined.
* build-tools повторяет установку. В build/analysis скрипт создаёт venv с Keystone 0.9.2, Capstone 5.0.6 и Unicorn 2.1.4. Проверка собирает и выполняет PowerPC big-endian li r3,42. Unicorn и QEMU предназначены только для эталонных проверок на хосте. Их нет в IPA.
* tools/fetch.py XenonRecomp XenosRecomp извлекает указанные SHA и подмодули, включая сборку DXC от renderbag на 12395e36295f950361ca842d8cc461492412facc. Без аргументов загружает все 14 исходных деревьев, без подмодулей у справочных проектов. Выполнять только в отдельном облачном задании с достаточным диском. Файл [lock.json](../third_party/lock.json) фиксирует исходники и ориентиры лицензирования. Эти ревизии для изучения могут отличаться от пакетных версий.
* tools/build.sh собирает XenonAnalyse, XenonRecomp, XenosRecomp, проверяет их командный интерфейс и версию DXC. tools/distributions.sh сверяет SHA-256 официальных архивов ReXGlue 0.16.0 и Ghidra 12.2, запрашивает версию ReXGlue и импортирует собственный 8-байтный образ PowerPC в Ghidra через analyzeHeadless с JDK 25. Эти проверки не доказывают совместимость конкретных XEX и шейдеров.

## Интерфейсы для будущих проектов

Для собственного открытого XEX при наличии таблиц переходов можно использовать следующий порядок. В TOML конфигурации укажите путь к входному образу, выходной каталог и параметры согласно README загруженного XenonRecomp. Результат XenonAnalyse требует проверки границ функций и адресов переходов вручную.

```bash
build/XenonRecomp/XenonAnalyse/XenonAnalyse "$INPUT_XEX" "$JUMP_TABLE_TOML"
build/XenonRecomp/XenonRecomp/XenonRecomp "$CONFIG_TOML" "$PPC_CONTEXT_HEADER"
build/XenosRecomp/XenosRecomp/XenosRecomp "$SHADER_INPUT" "$OUTPUT" "$COMMON_SHADER_HEADER"
build/dist/linux-amd64/bin/rexglue --help
```

ReXGlue использует C++23, для сборки его исходников под Linux нужен Clang 20 или выше. Поэтому выбран готовый Linux SDK. Его CMake не объявляет iOS целевой платформой. Сгенерированный внешними рекомпиляторами код требует собственного контекста и адаптации ABI. Тестовое приложение использует отдельный сокращённый генератор. Xenia служит справочником по Xenos и PowerPC. MoltenVK рассматривается как резервный вариант, в нативную сборку Metal не входит. LLVM и инструменты Khronos используются через пакеты Ubuntu для экономии времени.

Лицензии отдельных файлов и подмодулей проверяйте отдельно перед распространением. В частности, компоненты GPL остаются инструментами хоста. Ни инструменты, ни сторонние исходники не должны включаться в релиз приложения автоматически.
