# Setup

How to run this dbt project, and how to point dbt Cloud at this repository.

- **Repository:** https://github.com/harrisoncabe/nyc-noise-outdoor-dining-dbt
- **Project models:** `models/group10/` (`staging/`, then `marts/`, then `analysis/`)
- **Warehouse:** BigQuery. The source project is `{{ target.project }}`, so the models build in whichever GCP project the dbt connection uses.

---

## 1. Point dbt Cloud at this repository

This project began as a copy of `mehdi-mammadov/baruch-cis-9440-project` (branch `milestone4-group10`). If your dbt Cloud project still points at that repo, dbt Cloud will build *his* code, not this repo's. These steps need **Account Admin** or **Project Admin** in dbt Cloud. If the account belongs to your partner, he has to do them or give you that role.

### 1a. Link your GitHub account to dbt Cloud (one time)
1. Log in at https://dg391.us1.dbt.com.
2. Click your profile icon (bottom left), then **Account settings**, then **Your profile**, then **Linked accounts** (some versions say **Integrations**).
3. Next to **GitHub**, click **Link** and approve it on GitHub.
4. GitHub asks where to install the **dbt Cloud** app. Choose your account `harrisoncabe` and either **All repositories** or **Only select repositories**, then `nyc-noise-outdoor-dining-dbt`.

### 1b. Swap the project's repository
1. Go to **Account settings**, then **Projects**, then open the project.
2. Under **Repository**, click the current repo link, then **Edit**, then **Disconnect**. The project's environments, jobs and connection stay as they are. Only the git link changes.
3. Click **Configure repository**, then **GitHub**, then choose `harrisoncabe/nyc-noise-outdoor-dining-dbt`.
   - If it isn't in the list, go back to step 1a.4 and give the dbt Cloud app access to this repo.
4. Save.

### 1c. Check the warehouse connection and environments
1. Go to **Account settings**, then **Connections**, and open the BigQuery connection. Check that **Project ID** is `hcabe-507513`, or whichever project the dashboard should read from. If it shows `mehdi-baruch`, everything builds there.
   - To use `hcabe-507513`, that GCP project needs a service account with **BigQuery Data Editor** and **BigQuery Job User**. Upload its JSON key here, in dbt Cloud's UI. Never commit the key to git.
2. **Deploy**, then **Environments**, then **Development**: set the **Default branch** (custom branch) to `main`.
3. **Your profile**, then **Credentials**, then this project: set the **Dataset** to a development dataset. `generate_schema_name` sends each model to the `+schema:` set in `dbt_project.yml`, so `nyc_project_staging_dev` and `nyc_project_marts_dev`. Models without a schema go to this dataset.
4. Open **Develop (Studio IDE)**. The file tree should show this repo's `SETUP.md`. Run `dbt deps`, then `dbt build`.

---

## 2. Run from the terminal with the dbt Cloud CLI

The Cloud CLI runs your **local files** in dbt Cloud, using the project's Development environment and your credentials. It works even before step 1. Step 1 is needed for the web IDE and scheduled jobs.

1. Install it once, from the official GitHub release:
   ```bash
   mkdir -p ~/.local/bin
   curl -sSL https://github.com/dbt-labs/dbt-cli/releases/download/v0.40.26/dbt_0.40.26_linux_amd64.tar.gz \
     | tar -xz -C ~/.local/bin dbt
   echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc   # optional
   ```
2. In dbt Cloud, go to **Develop**, then **Configure dbt Cloud CLI**, and download `dbt_cloud.yml`. Put it at `~/.dbt/dbt_cloud.yml` with `chmod 600`. **It contains your API token, so never commit it.** `.gitignore` blocks it in case it lands in the repo folder.
3. `dbt_project.yml` must have this block (filled in from `dbt_cloud.yml`):
   ```yaml
   dbt-cloud:
     project-id: <your dbt Cloud project id>
   ```
4. The devcontainer firewall (`.devcontainer/init-firewall.sh`) must allow your dbt Cloud host (this account: `dg391.us1.dbt.com`; generic: `cloud.getdbt.com`). Rebuild the container after you change it.
5. Check it, then build:
   ```bash
   dbt environment show   # shows the account, project and environment the CLI will use
   dbt deps
   dbt build              # runs every model, then every test
   ```

---

## 3. Looker Studio

The dashboard reads the analysis tables that dbt builds in BigQuery. In Looker Studio, click **Add data**, then **BigQuery**, then the project, the analysis dataset, and the table. Rebuilding with dbt replaces each table under the same name, so the charts keep working. **Renaming a model or a column breaks the charts that use it.** Looker Studio caches query results for about 12 hours, so after a rebuild click **Refresh data** to see the new numbers.
