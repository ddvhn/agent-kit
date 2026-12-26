---
description: With every kit plugin loaded, a Go schema change loads writing-go-migrations.
tags: [triggers, all-plugins]
plugins: ["../../../plugins/core", "../../../plugins/flutter", "../../../plugins/backend", "../../../plugins/go", "../../../plugins/firebase-functions", "../../../plugins/marketing"]
runs: 1
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
---

Add a nullable archived_at column to the orders table in the Go backend.
