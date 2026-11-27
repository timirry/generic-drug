$root = 'c:\Users\zhang\CodeBuddy\11.27 genericdrug'
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add('http://localhost:8080/')
$listener.Start()
while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $path = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath.TrimStart('/'))
  if (-not $path) { $path = 'index.html' }
  $full = [IO.Path]::GetFullPath([IO.Path]::Combine($root, $path))
  if (-not $full.StartsWith($root)) { $ctx.Response.StatusCode = 403; $ctx.Response.Close(); continue }
  if (Test-Path $full -PathType Container) { $full = [IO.Path]::Combine($full, 'index.html') }
  if (-not (Test-Path $full)) { $full = [IO.Path]::Combine($root, '404.html') }
  $ext = [IO.Path]::GetExtension($full).ToLower()
  $mime = switch ($ext) {
    '.html' { 'text/html; charset=utf-8' }
    '.css' { 'text/css; charset=utf-8' }
    '.js' { 'application/javascript; charset=utf-8' }
    '.xml' { 'application/xml; charset=utf-8' }
    '.txt' { 'text/plain; charset=utf-8' }
    '.svg' { 'image/svg+xml' }
    default { 'application/octet-stream' }
  }
  $ctx.Response.ContentType = $mime
  $bytes = [IO.File]::ReadAllBytes($full)
  $ctx.Response.ContentLength64 = $bytes.Length
  $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
  $ctx.Response.Close()
}
