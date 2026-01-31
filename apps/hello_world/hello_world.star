load("render.star", "render")

def main(_):
    return render.Root(
        child = render.Box(
            render.Row(
                expanded = True,
                main_align = "center",
                cross_align = "center",
                children = [
                    render.Text("Hello, Tidbyt!"),
                ],
            ),
        ),
    )
