---
description: With every kit plugin loaded, a Firestore repository request loads creating-firestore-repositories.
tags: [triggers, all-plugins]
plugins: ["../../../plugins/core", "../../../plugins/flutter", "../../../plugins/backend", "../../../plugins/go", "../../../plugins/firebase-functions", "../../../plugins/marketing"]
runs: 1
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
---

Add a Firestore repository for the new TourEntity in the functions backend: get by id, list by owner, create within a transaction.
