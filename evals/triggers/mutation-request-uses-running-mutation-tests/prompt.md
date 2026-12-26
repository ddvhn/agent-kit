---
description: With every kit plugin loaded, a mutation testing request in Russian loads running-mutation-tests.
tags: [triggers, all-plugins]
plugins: ["../../../plugins/core", "../../../plugins/flutter", "../../../plugins/backend", "../../../plugins/go", "../../../plugins/firebase-functions", "../../../plugins/marketing"]
runs: 1
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
---

Прогони мутационные тесты по изменённым файлам и закрой выжившие мутанты.
