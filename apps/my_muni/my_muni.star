"""
Applet: My Muni
Summary: Local bus times
Description: Shows arrival times for two bus routes at configured stops.
Author: Tony
"""

load("encoding/json.star", "json")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

# 511.org API endpoint
PREDICTIONS_URL = "https://api.511.org/transit/StopMonitoring?api_key=%s&agency=SF&stopCode=%s&format=json"

# Colors
COLOR_DIRECTION = "#CCC"  # Light gray for IN/OUT (brighter for accessibility)
COLOR_TIMES = "#D4A017"  # Muted gold for arrival times
COLOR_ROUTE1_BG = "#008752"  # Green background for first route
COLOR_ROUTE1_TEXT = "#FFF"  # White text on green
COLOR_ROUTE2_BG = "#00539b"  # Blue background for second route (N line blue)
COLOR_ROUTE2_TEXT = "#FFF"  # White text on blue

# For local dev: set your API key here (don't commit it)
# Get a free key at https://511.org/open-data/token
DEV_API_KEY = ""

def main(config):
    api_key = config.get("api_key") or DEV_API_KEY
    if not api_key:
        return render.Root(
            child = render.Box(
                render.WrappedText(
                    content = "Set API key in config",
                    font = "tom-thumb",
                ),
            ),
        )

    # Get route and stop configuration
    route1 = config.get("route1", "")
    stop1_in = config.get("stop1_in", "")
    stop1_out = config.get("stop1_out", "")
    route2 = config.get("route2", "")
    stop2_in = config.get("stop2_in", "")

    if not route1 or not stop1_in:
        return render.Root(
            child = render.Box(
                render.WrappedText(
                    content = "Configure stops",
                    font = "tom-thumb",
                ),
            ),
        )

    # Fetch predictions for each configured stop
    rows = []

    if route1 and stop1_in:
        predictions = get_predictions(api_key, stop1_in, route1)
        rows.append(render_row(route1, "IN", predictions, COLOR_ROUTE1_BG, COLOR_ROUTE1_TEXT))

    if route1 and stop1_out:
        predictions = get_predictions(api_key, stop1_out, route1)
        rows.append(render_row(route1, "OUT", predictions, COLOR_ROUTE1_BG, COLOR_ROUTE1_TEXT))

    if route2 and stop2_in:
        predictions = get_predictions(api_key, stop2_in, route2)
        rows.append(render_row(route2, "IN", predictions, COLOR_ROUTE2_BG, COLOR_ROUTE2_TEXT))

    return render.Root(
        child = render.Column(
            expanded = True,
            main_align = "space_evenly",
            children = rows,
        ),
    )

def get_predictions(api_key, stop_id, route_filter):
    """Fetch and parse predictions for a stop, filtered by route."""
    url = PREDICTIONS_URL % (api_key, stop_id)
    res = http.get(
        url,
        ttl_seconds = 60,
        headers = {"Accept-Encoding": "identity"},  # Request uncompressed
    )

    if res.status_code != 200:
        print("API request failed: %d" % res.status_code)
        return []

    # 511.org returns UTF-8 BOM, strip it
    body = res.body().lstrip("\ufeff")

    data = json.decode(body)

    # Navigate the nested response structure
    delivery = data.get("ServiceDelivery", {})
    monitoring = delivery.get("StopMonitoringDelivery", {})
    if not monitoring:
        return []

    visits = monitoring.get("MonitoredStopVisit", [])
    if not visits:
        return []

    predictions = []
    now = time.now().unix

    for visit in visits:
        journey = visit.get("MonitoredVehicleJourney", {})
        line = journey.get("LineRef")

        # Filter by route
        if line != route_filter:
            continue

        call = journey.get("MonitoredCall", {})
        expected = call.get("ExpectedDepartureTime") or call.get("ExpectedArrivalTime")

        if not expected:
            continue

        # Parse ISO timestamp and calculate minutes
        expected_time = time.parse_time(expected)
        if expected_time:
            minutes = int((expected_time.unix - now) / 60)
            if minutes >= 0:
                predictions.append(minutes)

    # Sort and return first 3
    return sorted(predictions)[:3]

def render_row(route, direction, predictions, circle_color, text_color):
    """Render a single row: route, direction, and times."""

    # Format predictions as comma-separated string
    if predictions:
        times_str = ", ".join([str(m) for m in predictions])
    else:
        times_str = "--"

    return render.Padding(
        pad = (2, 0, 0, 0),  # Left padding
        child = render.Row(
            expanded = True,
            main_align = "start",
            cross_align = "center",
            children = [
                # Route number in colored circle
                render.Circle(
                    diameter = 9,
                    color = circle_color,
                    child = render.Text(route, font = "tom-thumb", color = text_color),
                ),
                render.Box(width = 2, height = 1),  # Spacer after circle
                # Direction in fixed-width column so times align
                render.Box(
                    width = 20,
                    height = 8,
                    child = render.Text(direction, color = COLOR_DIRECTION),
                ),
                # Times
                render.Text(times_str, color = COLOR_TIMES),
            ],
        ),
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "api_key",
                name = "511.org API Key",
                desc = "Your 511.org API key (get free at 511.org/open-data/token)",
                icon = "key",
            ),
        ],
    )
