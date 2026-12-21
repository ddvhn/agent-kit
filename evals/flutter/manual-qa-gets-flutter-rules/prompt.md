---
description: The SubagentStart hooks give core:manual-qa the Dart, UI, and testing rules.
tags: [smoke, subagents]
plugins: ["../../../plugins/flutter", "../../../plugins/core"]
runs: 1
max_turns: 4
allowed_tools: [Agent]
---

Use the Agent tool to run the core:manual-qa subagent with exactly this prompt: "Do not use any tools. Quote the first bullet under the heading # Dart in your context. If there is no such heading, reply exactly MISSING." Then repeat its reply verbatim.
