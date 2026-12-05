$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$listener = New-Object System.Net.HttpListener
$port = 0
foreach ($p in 8765..8775) {
  try {
    $tryListen = New-Object System.Net.HttpListener
    $tryListen.Prefixes.Add("http://127.0.0.1:$p/")
    $tryListen.Start()
    $tryListen.Stop()
    $tryListen.Close()
    $port = $p
    break
  } catch {
    continue
  }
}
if ($port -eq 0) { Write-Host "Bo'sh port topilmadi"; exit 1 }
$prefix = "http://127.0.0.1:$port/"
$listener.Prefixes.Add($prefix)
$listener.Start()
Start-Process $prefix
Write-Host "Ochiq dengiz: $prefix"
Write-Host "To'xtatish uchun Ctrl+C"
$types = @{
  '.html' = 'text/html; charset=utf-8'
  '.js'   = 'text/javascript'
  '.glb'  = 'model/gltf-binary'
  '.png'  = 'image/png'
  '.jpg'  = 'image/jpeg'
  '.jpeg' = 'image/jpeg'
  '.webp' = 'image/webp'
  '.wasm' = 'application/wasm'
}
while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $rel = [Uri]::UnescapeDataString($ctx.Request.Url.LocalPath.TrimStart('/'))
  if ([string]::IsNullOrWhiteSpace($rel)) { $rel = 'index.html' }
  $path = Join-Path $root ($rel -replace '/', '\')
  if ((Test-Path -LiteralPath $path) -and -not (Get-Item -LiteralPath $path).PSIsContainer) {
    $ext = [IO.Path]::GetExtension($path).ToLowerInvariant()
    $bytes = [IO.File]::ReadAllBytes($path)
    $ctx.Response.StatusCode = 200
    if ($types.ContainsKey($ext)) { $ctx.Response.ContentType = $types[$ext] } else { $ctx.Response.ContentType = 'application/octet-stream' }
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
  } else {
    $msg = [Text.Encoding]::UTF8.GetBytes('Topilmadi')
    $ctx.Response.StatusCode = 404
    $ctx.Response.ContentType = 'text/plain; charset=utf-8'
    $ctx.Response.OutputStream.Write($msg, 0, $msg.Length)
  }
  $ctx.Response.Close()
}
