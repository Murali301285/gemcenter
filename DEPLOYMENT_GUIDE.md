# 🚀 Deployment Guide for Windows Server (IIS)

**Build Status**: ✅ Success
**Build Location**: `build/web`

---

## 1. Prerequisites
- **Windows Server** with **IIS** enabled.
- **IIS URL Rewrite Module** installed (Required for the `web.config` to work).
  - Download: [IIS URL Rewrite](https://www.iis.net/downloads/microsoft/url-rewrite)

## 2. Deployment Steps

1.  **Locate Build Files**:
    - Go to your project folder: `d:\Dev\GemCenterAG\build\web`
    - You should see `index.html`, `main.dart.js`, `assets/`, and `web.config`.

2.  **Copy to Server**:
    - Copy the **entire contents** of the `build\web` folder to your server.
    - Recommended Path: `C:\inetpub\wwwroot\GemCenterAG`

3.  **Configure IIS**:
    - Open **IIS Manager**.
    - Right-click **Sites** and select **Add Website**.
    - **Site name**: `GemCenterAG`
    - **Physical path**: `C:\inetpub\wwwroot\GemCenterAG` (or wherever you copied the files).
    - **Binding**: Set the Port (e.g., `8080` or `80`).
    - Click **OK**.

4.  **Verify Permissions**:
    - Ensure the `IIS_IUSRS` group has **Read & Execute** permissions on the folder.

## 3. Troubleshooting

- **404 on Refresh**: 
  - This means the `web.config` is not working or URL Rewrite module is missing.
  - Install URL Rewrite module and restart IIS.

- **MIME Type Errors**:
  - If fonts or icons don't load, check if `.woff` or `.json` MIME types are enabled. The included `web.config` should handle this automatically.
