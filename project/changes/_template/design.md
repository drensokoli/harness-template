# Design for <id>

## Screens and states
<per screen: new or changed, route, the pattern from docs/patterns/ it uses, and each state (empty, loading, error, sparse, dense, long text): what it shows>

## Waits
<each new action, page load or upload: the request, what shows while waiting, what shows if it fails; each becomes a row in specs/04-screens.md and a feedback test>

## Patterns
<patterns reused; any new pattern, why the existing ones do not fit, and its entry for docs/patterns/>

## Copy
<new texts in the default language (all languages are added in the tasks), button labels and the toasts they produce, error messages that say how to fix it>

## Data and API
<new or changed tables, fields, access rules, endpoints and contracts; settings with defaults>

## Migration and rollout
<additive only, or expand-contract steps if the product is live; a feature switch if risky; how to undo>

## Tests
<which scenarios become unit, integration and end-to-end tests; which screens are added to ops/project.json screens.routes>
