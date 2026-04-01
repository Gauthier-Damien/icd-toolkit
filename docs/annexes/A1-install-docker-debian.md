# Annexe A1 — Installer Docker sur Debian x64

> Procédure complète pour installer Docker Engine et Docker Compose
> sur une VM Debian (Bookworm / Bullseye / Buster).

---

## Vérification préalable

```bash
# Vérifier la version Debian
lsb_release -a
# ou
cat /etc/debian_version

# Vérifier l'architecture
uname -m   # doit afficher : x86_64
```

---

## 1. Désinstaller les anciennes versions

```bash
sudo apt-get remove -y \
  docker \
  docker-engine \
  docker.io \
  containerd \
  runc \
  docker-compose \
  docker-compose-plugin

# Nettoyer les répertoires
sudo rm -rf /var/lib/docker
sudo rm -rf /var/lib/containerd
```

---

## 2. Installer les dépendances

```bash
sudo apt-get update
sudo apt-get install -y \
  ca-certificates \
  curl \
  gnupg \
  lsb-release \
  apt-transport-https
```

---

## 3. Ajouter le dépôt officiel Docker

```bash
# Créer le répertoire pour les clés
sudo install -m 0755 -d /etc/apt/keyrings

# Télécharger et ajouter la clé GPG Docker
curl -fsSL https://download.docker.com/linux/debian/gpg | \
  sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

# Ajouter le dépôt Docker
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/debian \
  $(lsb_release -cs) stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
```

---

## 4. Installer Docker Engine

```bash
sudo apt-get update
sudo apt-get install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin
```

---

## 5. Démarrer et activer Docker

```bash
sudo systemctl start docker
sudo systemctl enable docker

# Vérifier
sudo systemctl status docker
```

---

## 6. Permettre à l'utilisateur courant d'utiliser Docker

```bash
# Ajouter l'utilisateur au groupe docker (remplacer $USER par ton nom)
sudo usermod -aG docker $USER

# IMPORTANT : se déconnecter et se reconnecter, ou :
newgrp docker

# Tester sans sudo
docker run hello-world
```

---

## 7. Vérification finale

```bash
docker --version
# Docker version 24.x.x, build xxxxx

docker compose version
# Docker Compose version v2.x.x

docker run hello-world
# Should print: "Hello from Docker!"

# Tester docker compose
mkdir /tmp/test-compose && cd /tmp/test-compose
cat > docker-compose.yml << 'EOF'
services:
  hello:
    image: hello-world
EOF
docker compose run hello
cd ~ && rm -rf /tmp/test-compose
```

---

## 8. Configuration supplémentaire (optionnel)

### Configurer le daemon Docker

```bash
sudo cat > /etc/docker/daemon.json << 'EOF'
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  },
  "default-address-pools": [
    {"base": "172.17.0.0/16", "size": 24}
  ]
}
EOF
sudo systemctl restart docker
```

### Activer l'accès au registry GitLab local

```bash
# Si GitLab est sur localhost (HTTP, pas HTTPS)
sudo cat > /etc/docker/daemon.json << 'EOF'
{
  "insecure-registries": ["localhost:5050", "192.168.56.101:5050"]
}
EOF
sudo systemctl restart docker
```

---

## 9. Désinstallation (si nécessaire)

```bash
sudo apt-get purge -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo rm -rf /var/lib/docker /var/lib/containerd /etc/docker
sudo rm /etc/apt/keyrings/docker.gpg
sudo rm /etc/apt/sources.list.d/docker.list
```

---

## Résolution de problèmes courants

### "Cannot connect to the Docker daemon"

```bash
# Vérifier que Docker tourne
sudo systemctl status docker

# Si arrêté, démarrer
sudo systemctl start docker
```

### "Got permission denied while trying to connect to the Docker daemon"

```bash
# Vérifier que l'utilisateur est dans le groupe docker
groups $USER | grep docker

# Si non, ajouter et reconnecter
sudo usermod -aG docker $USER
newgrp docker
```

### "No space left on device"

```bash
# Nettoyer les images/containers inutiles
docker system prune -af
docker volume prune -f
```
