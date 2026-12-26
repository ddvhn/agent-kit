---
description: With every kit plugin loaded, a Firestore rules request in Russian loads securing-firebase-data.
tags: [triggers, all-plugins]
plugins: ["../../../plugins/core", "../../../plugins/flutter", "../../../plugins/backend", "../../../plugins/go", "../../../plugins/firebase-functions", "../../../plugins/marketing"]
runs: 1
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
---

Закрой Firestore security rules для коллекции tours: читать может только владелец.
