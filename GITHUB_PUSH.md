# GitHub Push Guide

Recommended repository name: `router-16x16`

```bash
cd router_16x16
make clean
git init
git add .
git commit -m "Initial commit: 16x16 bit-serial router"
git branch -M main
git remote add origin https://github.com/<YOUR_USERNAME>/router-16x16.git
git push -u origin main
```

Before pushing:

```bash
make regression
make lint
```
