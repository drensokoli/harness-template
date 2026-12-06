# 02 — Architecture

## Purpose
How the system is put together, and which boundaries the code must respect (the code-critic and dependency-cruiser check them).

## System
{{FILL: apps, packages, services and what talks to what (a small ASCII diagram is fine); hosting per part; the preset's layout}}

## Boundaries (enforced)
{{FILL: allowed dependency directions, e.g. "apps → packages/core → nothing app-specific", "UI never imports the database client", "all external HTTP goes through one client with timeouts"}}

## Environments
{{FILL: local (what runs in Docker), preview, production; what differs; which services have local stand-ins or simulators}}

## External services
{{FILL: each service, what it is for, the free-tier limits, what happens when it is down}}

## Non-goals
{{FILL}}
