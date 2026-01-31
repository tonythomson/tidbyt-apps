# CLAUDE.md - Tidbyt Development Guide

This repo contains Tidbyt apps written in Starlark using the Pixlet toolkit.

## What is Tidbyt?

Tidbyt is a 64x32 RGB LED matrix display. Apps render small animations/images as WebP files that get pushed to the device.

## Technology Stack

- **Starlark**: Python-like scripting language (no loops over arbitrary ranges, no recursion, deterministic execution)
- **Pixlet**: CLI tool and runtime for building/testing apps
- **Output**: WebP or GIF animations

## App Structure

Every app requires a `main(config)` function returning a `render.Root` widget:

```starlark
load("render.star", "render")

def main(config):
    return render.Root(
        child = render.Text("Hello, World!")
    )
```

Optional `get_schema()` function for user-configurable options in the mobile app.

## Common Imports

```starlark
load("render.star", "render")           # UI widgets
load("http.star", "http")               # HTTP requests
load("cache.star", "cache")             # Key-value caching
load("encoding/json.star", "json")      # JSON parsing
load("encoding/base64.star", "base64")  # Base64 encoding
load("time.star", "time")               # Time operations
load("schema.star", "schema")           # Config schema
load("secret.star", "secret")           # Encrypted secrets
load("humanize.star", "humanize")       # Human-readable formatting
```

## Key Widgets

| Widget | Purpose |
|--------|---------|
| `Root` | Top-level container (required), accepts `delay` for animation speed |
| `Row` | Horizontal layout |
| `Column` | Vertical layout |
| `Stack` | Overlay widgets on top of each other |
| `Box` | Container with optional background color, padding |
| `Text` | Text display with font/color options |
| `WrappedText` | Text that wraps to fit width |
| `Image` | PNG, JPEG, GIF, or SVG (as bytes or base64) |
| `Marquee` | Scrolling content (horizontal or vertical) |
| `Animation` | Frame-by-frame animation from child widgets |
| `Sequence` | Sequential display of children |
| `Circle` | Filled circle |
| `Padding` | Add spacing around child |
| `Plot` | Data visualization |
| `PieChart` | Circular chart |

### Layout Alignment

For Row, Column, Stack:
- `main_align`: "start", "end", "center", "space_between", "space_evenly", "space_around"
- `cross_align`: "start", "end", "center"
- `expanded`: True to fill available space

### Colors

CSS-like hex format: `"#rgb"`, `"#rrggbb"`, `"#rgba"`, `"#rrggbbaa"`

## Pixlet CLI Commands

```bash
pixlet serve app.star            # Live preview at localhost:8080 (--watch is default)
pixlet render app.star           # Generate WebP output
pixlet render app.star -o out.gif --gif  # Generate GIF
pixlet render app.star key=value # Pass config values to render
pixlet push <device-id> <file> --api-token <token>  # Push to device
pixlet push <device-id> <file> --api-token <token> --installation-id <id>  # Persist in rotation
pixlet check app.star            # Lint/validate app
pixlet format app.star           # Auto-format code
pixlet create                    # Scaffold new app
pixlet profile app.star          # Performance profiling
pixlet encrypt <app-id> <value>  # Encrypt secrets
```

**Note:** `pixlet serve` does not accept config values - only `pixlet render` does. For local development with config, use `pixlet render` with `--gif` output or create a serve script that injects values.

## Best Practices

### Caching
HTTP responses can be cached directly with `ttl_seconds` parameter:
```starlark
def get_data():
    resp = http.get("https://api.example.com/data", ttl_seconds=300)
    if resp.status_code == 200:
        return resp.json()
    return None
```

For custom caching (non-HTTP data), use the cache module:
```starlark
def get_cached_value():
    cached = cache.get("my_key")
    if cached:
        return json.decode(cached)

    # compute value...
    cache.set("my_key", json.encode(value), ttl_seconds=300)
    return value
```

Note: Cache is shared across all installations of an app, not per-user.

### Error Handling
- Avoid `fail()` - it halts execution permanently
- Return cached data or display fallback content on errors
- Always check `resp.status_code` for HTTP requests

### Config Defaults
Always provide defaults for config values:
```starlark
def main(config):
    name = config.get("name") or "World"
    # or use: config.str("name", "World")
```

### Display Constraints
- Canvas is 64x32 pixels
- Keep text short - use Marquee for longer content
- Test with `pixlet serve` to see actual rendering
- The "tb-8" font is the default; other fonts available

### Secrets
Never hardcode API keys. Use `pixlet encrypt` and `secret.decrypt()`:
```starlark
ENCRYPTED_API_KEY = "encrypted-string-here"

def main(config):
    api_key = secret.decrypt(ENCRYPTED_API_KEY)
    if not api_key:
        # Local dev fallback
        api_key = config.get("dev_api_key")
```

## Schema for User Configuration

```starlark
def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "name",
                name = "Name",
                desc = "Name to display",
                icon = "user",
                default = "World",
            ),
            schema.Toggle(
                id = "animate",
                name = "Animate",
                desc = "Enable animation",
                icon = "play",
                default = True,
            ),
            schema.Dropdown(
                id = "speed",
                name = "Speed",
                desc = "Animation speed",
                icon = "gauge",
                default = "medium",
                options = [
                    schema.Option(display = "Slow", value = "slow"),
                    schema.Option(display = "Medium", value = "medium"),
                    schema.Option(display = "Fast", value = "fast"),
                ],
            ),
        ],
    )
```

Schema field types: Text, Toggle, Color, Datetime, Dropdown, PhotoSelect, Typeahead, LocationBased, Generated, OAuth2

## File Organization

```
/apps/
  /myapp/
    myapp.star       # Main app code
    manifest.yaml    # App metadata (for community submission)
    myapp.gif        # Preview screenshot
    icons/           # App-specific icons (base64 encoded in code)
/shared/             # Shared utilities across apps
```

## Gotchas

### API Response Compression
Some APIs (like 511.org) return gzip-compressed responses that Pixlet's http module doesn't automatically decompress. Request uncompressed data:
```starlark
resp = http.get(url, headers={"Accept-Encoding": "identity"})
```

### UTF-8 BOM
Some APIs return a UTF-8 byte-order mark that breaks JSON parsing. Strip it:
```starlark
body = resp.body().lstrip("\ufeff")
data = json.decode(body)
```

### Installation IDs
When using `pixlet push --installation-id`, the ID must be alphanumeric only (a-z, A-Z, 0-9). No underscores, dashes, or special characters.

### Box Child Requirement
`render.Box` cannot have `child = None`. If conditionally showing content, use an empty placeholder:
```starlark
child = render.Text(value) if value else render.Box(width=1, height=1)
```

## Resources

- [Pixlet GitHub](https://github.com/tidbyt/pixlet)
- [Pixlet Docs](https://github.com/tidbyt/pixlet/tree/main/docs)
- [Community Apps](https://github.com/tidbyt/community)
- [Tidbyt Dev Docs](https://tidbyt.dev/docs)
- [Tronbyt Fork](https://github.com/tronbyt/pixlet) - More actively maintained fork
