---
name: setup-backups
description: Encrypted weekly database backups to the R2 backups bucket with a monthly restore drill (GitHub Actions), proven by one green backup and one green drill. Use for the launch step "backups", or when a backup run fails.
---

# Backups

Free database tiers often have no backups or short retention. This is the safety net, and it only counts once a restore has worked.

Needs: the `<slug>-backups` bucket (`provision-storage`), the repo on GitHub, the database's **direct** connection string (port 5432) in the project secrets file.

1. A key that can **only** write the backups bucket (same recipe as the app key in `provision-storage`, scoped to `<slug>-backups`; save it as `R2_BACKUP_TOKEN_VALUE`, then `harness secret sha256 BACKUP_S3_SECRET_ACCESS_KEY R2_BACKUP_TOKEN_VALUE`).
2. A passphrase: `harness secret gen BACKUP_PASSPHRASE`.
3. GitHub secrets, values through stdin only:
   ```bash
   .harness/bin/harness run --creds BACKUP_PASSPHRASE -- bash -c 'printf %s "$BACKUP_PASSPHRASE" | gh secret set BACKUP_PASSPHRASE'
   ```
   The same for `BACKUP_DATABASE_URL`, `BACKUP_S3_ACCESS_KEY_ID`, `BACKUP_S3_SECRET_ACCESS_KEY`; `BACKUP_S3_ENDPOINT` and `BACKUP_S3_BUCKET` are not secret (`gh secret set NAME --body …` is fine for them). `gh secret list` shows the names.
4. Copy `.harness/templates/backup.yml` to `.github/workflows/backup.yml`, set `PG_MAJOR` and the container tags to the server's major version, commit and push.
5. Run it once and come back later rather than polling:
   ```bash
   gh workflow run backup.yml -f task=backup
   gh run list --workflow backup.yml --limit 1      # then gh run view <id> --log-failed only if it failed
   gh workflow run backup.yml -f task=restore-drill
   ```

When a run fails: 403 on upload means the key can't write that bucket or the endpoint lacks `.eu.`. A host-name error or timeout means the URL is the pooler, not the direct connection. A version mismatch means `PG_MAJOR` and the container tags are wrong. A restore that fails on missing roles or extensions means you add them in the drill's setup line.

Tell the owner: GitHub emails them when a scheduled run fails; the passphrase is in the project secrets file and without it the backups can't be read.

## Done when
One green `backup` run and one green `restore-drill` run. `harness launch done backups --note "backup + drill green on <date>"`.
