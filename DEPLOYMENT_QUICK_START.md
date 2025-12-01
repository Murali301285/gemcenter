# 🚀 Quick Deployment Guide - Windows Server

**For**: Gem Center Flutter Web App  
**Target**: Windows Server with IIS  
**Time**: 30 minutes (first time)  

---

## 📦 **Step 1: Build the App (Development Machine)**

```powershell
# Option A: Use the build script
.\build-for-production.ps1

# Option B: Manual build
flutter build web --release
```

**Output**: `build\web\` folder

---

## 🖥️ **Step 2: Prepare Windows Server**

### **Install IIS:**
```powershell
Install-WindowsFeature -name Web-Server -IncludeManagementTools
```

### **Install URL Rewrite Module:**
Download and install from: https://www.iis.net/downloads/microsoft/url-rewrite

---

## 📁 **Step 3: Deploy Files**

1. **Copy** `build\web\` contents to server:
   - Destination: `C:\inetpub\wwwroot\gemcenter\`

2. **Copy** `web.config.template` to server:
   - Rename to: `web.config`
   - Place in: `C:\inetpub\wwwroot\gemcenter\web.config`

---

## 🌐 **Step 4: Create IIS Website**

```powershell
# Create app pool
New-WebAppPool -Name "GemCenterPool"
Set-ItemProperty IIS:\AppPools\GemCenterPool -Name managedRuntimeVersion -Value ""

# Create website
New-Website -Name "GemCenter" `
    -ApplicationPool "GemCenterPool" `
    -PhysicalPath "C:\inetpub\wwwroot\gemcenter" `
    -Port 80
```

---

## 🔥 **Step 5: Configure Firewall**

```powershell
# Allow HTTP
New-NetFirewallRule -DisplayName "Gem Center HTTP" `
    -Direction Inbound -Protocol TCP -LocalPort 80 -Action Allow
```

---

## ✅ **Step 6: Test**

1. **On server**: http://localhost
2. **From network**: http://SERVER_IP
3. **Verify**: Login, icons, navigation work

---

## 🔄 **Updating the App**

```powershell
# 1. Build new version
flutter build web --release

# 2. Stop site
Stop-Website -Name "GemCenter"

# 3. Copy files
Copy-Item -Path "build\web\*" `
    -Destination "C:\inetpub\wwwroot\gemcenter\" `
    -Recurse -Force

# 4. Start site
Start-Website -Name "GemCenter"
```

---

## 🐛 **Troubleshooting**

| Issue | Solution |
|-------|----------|
| 404 on refresh | Install URL Rewrite Module |
| App doesn't load | Check `web.config` exists |
| Icons don't show | Firebase CORS configured (✅ done) |
| Slow performance | Enable compression in IIS |

---

## 📞 **Need Help?**

See full guide: **`WINDOWS_SERVER_DEPLOYMENT.md`**

---

**Quick Start Complete!** 🎉
