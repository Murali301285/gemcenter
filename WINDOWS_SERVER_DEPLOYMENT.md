# 🚀 Deploy Gem Center to Windows Server with IIS

**Date**: November 26, 2025  
**Target**: Windows Server with IIS  
**App**: Gem Center Flutter Web App  
**Status**: Production Deployment Guide  

---

## 📋 **Prerequisites**

### **On Windows Server:**
- ✅ Windows Server 2016 or later
- ✅ IIS (Internet Information Services) installed
- ✅ URL Rewrite Module for IIS
- ✅ .NET Framework 4.5 or later

### **On Development Machine:**
- ✅ Flutter SDK installed
- ✅ Project working locally

---

## 🎯 **Deployment Steps**

### **STEP 1: Build Flutter Web App**

On your development machine:

```powershell
# Navigate to project directory
cd d:\Dev\GemCenterAG

# Build for production
flutter build web --release

# Build output will be in: build\web\
```

**What this does:**
- ✅ Compiles Flutter app to optimized JavaScript
- ✅ Minifies code for production
- ✅ Creates static files ready for deployment
- ✅ Output folder: `build\web\`

---

### **STEP 2: Prepare Deployment Package**

1. **Locate build folder**:
   - Path: `d:\Dev\GemCenterAG\build\web\`

2. **Contents should include**:
   ```
   build/web/
   ├── index.html
   ├── main.dart.js
   ├── flutter.js
   ├── favicon.png
   ├── manifest.json
   ├── assets/
   ├── canvaskit/
   └── icons/
   ```

3. **Create deployment package**:
   - Compress `build\web\` folder to `gemcenter.zip`
   - Or copy entire `build\web\` folder

---

### **STEP 3: Install IIS on Windows Server**

If IIS is not installed:

1. **Open Server Manager**
2. **Add Roles and Features**
3. **Select**: Web Server (IIS)
4. **Install** with default features

**Or via PowerShell (as Administrator):**
```powershell
Install-WindowsFeature -name Web-Server -IncludeManagementTools
```

---

### **STEP 4: Install URL Rewrite Module**

**Required for Flutter web routing!**

1. **Download URL Rewrite Module**:
   - https://www.iis.net/downloads/microsoft/url-rewrite

2. **Install** the module

3. **Verify installation**:
   - Open IIS Manager
   - Select server
   - Look for "URL Rewrite" icon

**Or via PowerShell:**
```powershell
# Download
Invoke-WebRequest -Uri "https://download.microsoft.com/download/1/2/8/128E2E22-C1B9-44A4-BE2A-5859ED1D4592/rewrite_amd64_en-US.msi" -OutFile "urlrewrite.msi"

# Install
Start-Process msiexec.exe -Wait -ArgumentList '/i urlrewrite.msi /quiet'
```

---

### **STEP 5: Create Website in IIS**

#### **Option A: Using IIS Manager (GUI)**

1. **Open IIS Manager**
   - Start → Administrative Tools → IIS Manager

2. **Create Application Pool**
   - Right-click "Application Pools" → Add Application Pool
   - Name: `GemCenterPool`
   - .NET CLR version: `No Managed Code`
   - Click OK

3. **Create Website**
   - Right-click "Sites" → Add Website
   - **Site name**: `GemCenter`
   - **Application pool**: `GemCenterPool`
   - **Physical path**: `C:\inetpub\wwwroot\gemcenter`
   - **Binding**:
     - Type: `http`
     - IP: `All Unassigned`
     - Port: `80` (or your preferred port)
     - Host name: `gemcenter.yourdomain.com` (optional)
   - Click OK

4. **Copy Files**
   - Copy contents of `build\web\` to `C:\inetpub\wwwroot\gemcenter\`

#### **Option B: Using PowerShell**

```powershell
# Create application pool
New-WebAppPool -Name "GemCenterPool"
Set-ItemProperty IIS:\AppPools\GemCenterPool -Name managedRuntimeVersion -Value ""

# Create website directory
New-Item -Path "C:\inetpub\wwwroot\gemcenter" -ItemType Directory -Force

# Create website
New-Website -Name "GemCenter" `
    -ApplicationPool "GemCenterPool" `
    -PhysicalPath "C:\inetpub\wwwroot\gemcenter" `
    -Port 80

# Copy build files (run from dev machine or after copying zip)
Copy-Item -Path "d:\Dev\GemCenterAG\build\web\*" `
    -Destination "C:\inetpub\wwwroot\gemcenter\" `
    -Recurse -Force
```

---

### **STEP 6: Configure URL Rewrite Rules**

**CRITICAL for Flutter web routing!**

Create `web.config` in `C:\inetpub\wwwroot\gemcenter\`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
  <system.webServer>
    <rewrite>
      <rules>
        <!-- Rewrite all requests to index.html except for files that exist -->
        <rule name="Flutter Web Routes" stopProcessing="true">
          <match url=".*" />
          <conditions logicalGrouping="MatchAll">
            <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="true" />
            <add input="{REQUEST_FILENAME}" matchType="IsDirectory" negate="true" />
          </conditions>
          <action type="Rewrite" url="index.html" />
        </rule>
      </rules>
    </rewrite>
    
    <!-- MIME types for Flutter web -->
    <staticContent>
      <mimeMap fileExtension=".json" mimeType="application/json" />
      <mimeMap fileExtension=".wasm" mimeType="application/wasm" />
      <mimeMap fileExtension=".js" mimeType="application/javascript" />
    </staticContent>
    
    <!-- Enable compression -->
    <httpCompression>
      <dynamicTypes>
        <add mimeType="application/javascript" enabled="true" />
        <add mimeType="application/json" enabled="true" />
      </dynamicTypes>
      <staticTypes>
        <add mimeType="application/javascript" enabled="true" />
        <add mimeType="application/json" enabled="true" />
      </staticTypes>
    </httpCompression>
    
    <!-- Security headers -->
    <httpProtocol>
      <customHeaders>
        <add name="X-Content-Type-Options" value="nosniff" />
        <add name="X-Frame-Options" value="SAMEORIGIN" />
        <add name="X-XSS-Protection" value="1; mode=block" />
      </customHeaders>
    </httpProtocol>
  </system.webServer>
</configuration>
```

**Or create via PowerShell:**

```powershell
$webConfig = @"
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
  <system.webServer>
    <rewrite>
      <rules>
        <rule name="Flutter Web Routes" stopProcessing="true">
          <match url=".*" />
          <conditions logicalGrouping="MatchAll">
            <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="true" />
            <add input="{REQUEST_FILENAME}" matchType="IsDirectory" negate="true" />
          </conditions>
          <action type="Rewrite" url="index.html" />
        </rule>
      </rules>
    </rewrite>
    <staticContent>
      <mimeMap fileExtension=".json" mimeType="application/json" />
      <mimeMap fileExtension=".wasm" mimeType="application/wasm" />
      <mimeMap fileExtension=".js" mimeType="application/javascript" />
    </staticContent>
  </system.webServer>
</configuration>
"@

$webConfig | Out-File -FilePath "C:\inetpub\wwwroot\gemcenter\web.config" -Encoding UTF8
```

---

### **STEP 7: Configure Firewall**

**Allow HTTP/HTTPS traffic:**

```powershell
# Allow HTTP (port 80)
New-NetFirewallRule -DisplayName "Gem Center HTTP" `
    -Direction Inbound `
    -Protocol TCP `
    -LocalPort 80 `
    -Action Allow

# Allow HTTPS (port 443) - if using SSL
New-NetFirewallRule -DisplayName "Gem Center HTTPS" `
    -Direction Inbound `
    -Protocol TCP `
    -LocalPort 443 `
    -Action Allow
```

---

### **STEP 8: Test Deployment**

1. **Open browser on server**:
   - Navigate to: `http://localhost`
   - Or: `http://SERVER_IP`

2. **Test from another machine**:
   - Navigate to: `http://SERVER_IP`
   - Or: `http://gemcenter.yourdomain.com`

3. **Verify**:
   - ✅ App loads
   - ✅ Login works
   - ✅ Icons display
   - ✅ Navigation works
   - ✅ All features functional

---

## 🔒 **STEP 9: Configure HTTPS (Recommended)**

### **Option A: Self-Signed Certificate (Testing)**

```powershell
# Create self-signed certificate
$cert = New-SelfSignedCertificate `
    -DnsName "gemcenter.yourdomain.com" `
    -CertStoreLocation "cert:\LocalMachine\My"

# Bind to IIS
New-WebBinding -Name "GemCenter" `
    -Protocol https `
    -Port 443 `
    -SslFlags 0

# Get certificate thumbprint
$certThumbprint = $cert.Thumbprint

# Bind certificate
$binding = Get-WebBinding -Name "GemCenter" -Protocol https
$binding.AddSslCertificate($certThumbprint, "my")
```

### **Option B: Let's Encrypt (Free SSL)**

1. **Install Win-ACME**:
   - Download: https://www.win-acme.com/
   - Extract to `C:\win-acme\`

2. **Run Win-ACME**:
   ```powershell
   cd C:\win-acme
   .\wacs.exe
   ```

3. **Follow prompts**:
   - Select IIS website
   - Enter email
   - Accept terms
   - Certificate will be installed automatically

### **Option C: Commercial SSL Certificate**

1. **Purchase SSL certificate**
2. **Install certificate** in IIS
3. **Bind to website**

---

## 📊 **STEP 10: Performance Optimization**

### **Enable Compression**

Already included in `web.config`, but verify in IIS:

1. **Open IIS Manager**
2. **Select server**
3. **Open "Compression"**
4. **Enable**:
   - ✅ Enable dynamic content compression
   - ✅ Enable static content compression

### **Enable Caching**

Add to `web.config`:

```xml
<system.webServer>
  <staticContent>
    <clientCache cacheControlMode="UseMaxAge" cacheControlMaxAge="7.00:00:00" />
  </staticContent>
</system.webServer>
```

### **Configure Application Pool**

```powershell
# Set recycling
Set-ItemProperty IIS:\AppPools\GemCenterPool `
    -Name recycling.periodicRestart.time `
    -Value "1.05:00:00"

# Set idle timeout
Set-ItemProperty IIS:\AppPools\GemCenterPool `
    -Name processModel.idleTimeout `
    -Value "00:20:00"
```

---

## 🔄 **Updating the App**

### **When you make changes:**

1. **Build new version**:
   ```powershell
   cd d:\Dev\GemCenterAG
   flutter build web --release
   ```

2. **Stop IIS site**:
   ```powershell
   Stop-Website -Name "GemCenter"
   ```

3. **Copy new files**:
   ```powershell
   Copy-Item -Path "d:\Dev\GemCenterAG\build\web\*" `
       -Destination "C:\inetpub\wwwroot\gemcenter\" `
       -Recurse -Force
   ```

4. **Start IIS site**:
   ```powershell
   Start-Website -Name "GemCenter"
   ```

5. **Clear browser cache** on client machines

---

## 🐛 **Troubleshooting**

### **App doesn't load:**
- ✅ Check IIS site is started
- ✅ Check firewall rules
- ✅ Check `web.config` exists
- ✅ Check file permissions

### **404 errors on refresh:**
- ✅ Verify URL Rewrite module installed
- ✅ Check `web.config` rewrite rules
- ✅ Restart IIS

### **Icons don't display:**
- ✅ Firebase Storage CORS configured (already done)
- ✅ Check browser console for errors
- ✅ Verify internet connection from server

### **Slow performance:**
- ✅ Enable compression
- ✅ Enable caching
- ✅ Check server resources

---

## 📝 **Quick Deployment Checklist**

- [ ] Build app: `flutter build web --release`
- [ ] Install IIS on Windows Server
- [ ] Install URL Rewrite Module
- [ ] Create website in IIS
- [ ] Copy `build\web\` files to server
- [ ] Create `web.config` with rewrite rules
- [ ] Configure firewall
- [ ] Test locally on server
- [ ] Test from external machine
- [ ] Configure HTTPS (optional but recommended)
- [ ] Enable compression and caching
- [ ] Document server details

---

## 🎯 **Production Checklist**

- [ ] HTTPS enabled
- [ ] Firewall configured
- [ ] Backups configured
- [ ] Monitoring setup
- [ ] Update process documented
- [ ] DNS configured
- [ ] Load balancing (if needed)
- [ ] CDN (if needed)

---

## 📞 **Summary**

### **Deployment Steps:**
1. ✅ Build: `flutter build web --release`
2. ✅ Install IIS and URL Rewrite
3. ✅ Create website in IIS
4. ✅ Copy files to `C:\inetpub\wwwroot\gemcenter\`
5. ✅ Create `web.config` with rewrite rules
6. ✅ Configure firewall
7. ✅ Test and verify

### **Time Required:**
- First-time setup: 30-60 minutes
- Updates: 5-10 minutes

### **Difficulty:**
- Medium (requires Windows Server admin access)

---

**Your Gem Center app is ready for production deployment!** 🚀
