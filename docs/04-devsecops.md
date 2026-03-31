# 04 — DevSecOps (Sécurité dans le pipeline)

> Intégrer la sécurité dans chaque étape du pipeline CI/CD.
> Approche pragmatique pour l'épreuve EC03.

---

## A. Vue d'ensemble DevSecOps

```
Code → Lint (qualité) → Test → Build → Security → Deploy
                                          │
                              ┌───────────┴───────────┐
                              │           │           │
                           SAST       Dépendances  Image
                          (bandit)   (pip-audit)  (trivy)
```

---

## B. SAST Python — bandit

**Bandit** analyse le code Python à la recherche de vulnérabilités communes.

### Installation

```bash
pip install bandit
```

### Utilisation

```bash
# Analyse complète
bandit -r app/

# Avec rapport JSON
bandit -r app/ -f json -o bandit-report.json

# Seulement les sévérités HIGH et MEDIUM
bandit -r app/ -l -i

# Exclure des faux positifs
bandit -r app/ --skip B101,B601
```

### Dans le pipeline

```yaml
bandit:
  stage: security
  script:
    - pip install bandit
    - bandit -r app/ -f json -o bandit-report.json
    - bandit -r app/ -ll  # échoue sur HIGH severity
  artifacts:
    paths:
      - bandit-report.json
    when: always
```

### Codes de sévérité bandit

| Code  | Sévérité | Exemple                              |
|-------|----------|--------------------------------------|
| HIGH  | 🔴       | `subprocess.call(shell=True)`        |
| MEDIUM| 🟡       | Utilisation de `assert` en prod      |
| LOW   | 🟢       | Import de module potentiellement risqué |

### Faux positifs courants (à accepter)

```python
# B101 : assert dans les tests → normal
# B104 : bind 0.0.0.0 → normal pour un serveur
# B311 : random → ok si pas crypto
```

---

## C. Analyse des dépendances Python — pip-audit

**pip-audit** vérifie si les dépendances Python ont des CVE connues.

### Installation

```bash
pip install pip-audit
```

### Utilisation

```bash
# Analyser requirements.txt
pip-audit -r requirements.txt

# Format JSON
pip-audit -r requirements.txt -f json -o pip-audit-report.json

# Inclure les dépendances transitives
pip-audit -r requirements.txt --local
```

### Dans le pipeline

```yaml
pip-audit:
  stage: security
  script:
    - pip install pip-audit
    - pip-audit -r requirements.txt -f json -o pip-audit-report.json
  artifacts:
    paths:
      - pip-audit-report.json
    when: always
  allow_failure: true    # ne bloque pas le pipeline
```

---

## D. Scan d'image Docker — trivy

**Trivy** (Aqua Security) scanne les images Docker pour CVE OS + dépendances.

### Installation sur Debian

```bash
# Méthode 1 : binaire direct
curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh -s -- -b /usr/local/bin

# Méthode 2 : apt (repo Aqua)
sudo apt-get install -y wget apt-transport-https gnupg
wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | sudo apt-key add -
echo "deb https://aquasecurity.github.io/trivy-repo/deb generic main" | sudo tee /etc/apt/sources.list.d/trivy.list
sudo apt-get update && sudo apt-get install -y trivy
```

### Utilisation

```bash
# Scan simple
trivy image python:3.11-slim

# Scan avec seuil de sévérité
trivy image --severity HIGH,CRITICAL python:3.11-slim

# Export JSON
trivy image --format json --output trivy-report.json myapp:latest

# Seulement les packages (ignorer OS base)
trivy image --vuln-type library myapp:latest
```

### Dans le pipeline

```yaml
trivy:
  stage: security
  script:
    - trivy image --format json --output trivy-report.json "$CI_PROJECT_NAME:latest"
    - trivy image --severity HIGH,CRITICAL "$CI_PROJECT_NAME:latest"  # bloque sur HIGH/CRITICAL
  artifacts:
    paths:
      - trivy-report.json
    when: always
  allow_failure: true
```

---

## E. Détection de secrets — gitleaks (optionnel)

**Gitleaks** détecte les secrets (tokens, mots de passe) commis par erreur.

### Utilisation

```bash
# Via Docker
docker run --rm -v $(pwd):/path zricethezav/gitleaks:latest detect --source=/path

# Binaire direct
gitleaks detect --source . --report-path gitleaks-report.json
```

### Dans le pipeline

```yaml
gitleaks:
  stage: security
  image: zricethezav/gitleaks:latest
  script:
    - gitleaks detect --source . --report-path gitleaks-report.json
  artifacts:
    paths:
      - gitleaks-report.json
    when: always
  allow_failure: true
```

---

## F. Synthèse — Tableau des outils

| Outil      | Type          | Langage/Cible     | Rapport     | Intégration |
|------------|---------------|-------------------|-------------|-------------|
| bandit     | SAST          | Python (code)     | JSON/TXT    | pip install |
| pip-audit  | SCA           | Python (deps)     | JSON        | pip install |
| trivy      | Image scan    | Docker image      | JSON/HTML   | binaire/apt |
| gitleaks   | Secrets scan  | Git repository    | JSON        | Docker/bin  |

---

## G. Stratégie de seuils recommandée pour l'épreuve

```yaml
# Stratégie "informative" (ne bloque pas) :
allow_failure: true   # sur tous les jobs security

# Stratégie "bloquante critique" :
# - bandit : échoue sur HIGH (bandit -r app/ -ll)
# - trivy : échoue sur CRITICAL (--exit-code 1 --severity CRITICAL)
```

Pour l'épreuve, la stratégie **informative** (avec artefacts) est suffisante et
montre la démarche DevSecOps sans risquer de bloquer le pipeline sur des
faux positifs.

---

## H. Lire les rapports

### bandit-report.json

```bash
cat bandit-report.json | python3 -m json.tool | grep -A5 '"issue_severity": "HIGH"'
```

### pip-audit-report.json

```bash
cat pip-audit-report.json | python3 -m json.tool
# Chercher : "aliases" (CVE), "fix_versions"
```

### trivy-report.json

```bash
cat trivy-report.json | python3 -c "
import json, sys
data = json.load(sys.stdin)
for result in data.get('Results', []):
    for vuln in result.get('Vulnerabilities', []):
        if vuln.get('Severity') in ['HIGH', 'CRITICAL']:
            print(f\"{vuln['Severity']}: {vuln['VulnerabilityID']} - {vuln['PkgName']}\")
"
```
