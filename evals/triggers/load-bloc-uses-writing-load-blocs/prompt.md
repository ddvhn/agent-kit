---
description: With every kit plugin loaded, a load bloc request loads writing-load-blocs.
tags: [triggers, all-plugins]
plugins: ["../../../plugins/core", "../../../plugins/flutter", "../../../plugins/backend", "../../../plugins/go", "../../../plugins/firebase-functions", "../../../plugins/marketing"]
runs: 1
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
---

Write a LoadRouteStatsBloc for the route stats screen that loads stats by route id and supports pull-to-refresh.
