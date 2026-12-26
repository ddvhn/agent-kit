---
description: With every kit plugin loaded, a Patrol test request in Russian loads writing-patrol-tests.
tags: [triggers, all-plugins]
plugins: ["../../../plugins/core", "../../../plugins/flutter", "../../../plugins/backend", "../../../plugins/go", "../../../plugins/firebase-functions", "../../../plugins/marketing"]
runs: 1
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
---

Напиши Patrol тест: гость открывает маршрут и видит экран входа.
