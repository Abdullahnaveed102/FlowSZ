#!/usr/bin/env python3
"""Plot recorded compression quality and U280 throughput."""
from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import math
import os
from pathlib import Path
import tempfile

os.environ.setdefault("MPLCONFIGDIR", str(Path(tempfile.gettempdir()) / "flowsz-mpl-cache"))
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from matplotlib.legend_handler import HandlerTuple
from matplotlib.patches import Patch
from matplotlib.ticker import MaxNLocator
import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
FIGURES = ROOT / "generated/plots"
RESULTS = ROOT / "results"
NAVY, TEAL, ORANGE = "#234F78", "#008C95", "#C46727"
INK, GRAY, GRID = "#243442", "#78838C", "#DEE4E8"
SUITES = ("exaalt", "hurricane", "nyx")
NAMES = {"exaalt": "EXAALT", "hurricane": "Hurricane", "nyx": "NYX"}
BOUNDS = (1e-4, 1e-3, 1e-2)
AUDIT = {"generator": "generate_plots.py", "sources": {}, "figures": {}}


def table(path):
    payload = path.read_bytes()
    AUDIT["sources"][str(path.relative_to(ROOT))] = {
        "sha256": hashlib.sha256(payload).hexdigest()}
    return list(csv.DictReader(io.StringIO(payload.decode()), delimiter="\t"))


def full_field_rows():
    rows = table(RESULTS / "full_fields_8core.tsv")
    assert len(rows) == 75
    assert len({(r["dataset"], r["field"], float(r["relative_bound"])) for r in rows}) == 75
    assert sum(int(r["verified_values"]) for r in rows) == 3442569024
    for row in rows:
        assert row["verify_all"] == "1"
        assert int(row["verification_violations"]) == 0
        assert row["verified_values"] == row["source_values"]
        assert 0 < float(row["resident_host_input_GBps"]) <= float(row["aggregate_kernel_input_GBps"]) < 140.8
    return rows


def style():
    plt.rcParams.update({
        "font.family": "DejaVu Sans", "font.size": 8.0,
        "axes.labelsize": 8.0, "axes.titlesize": 8.8,
        "axes.titleweight": "bold", "axes.titlepad": 5,
        "axes.labelcolor": INK, "axes.edgecolor": GRAY, "text.color": INK,
        "xtick.color": INK, "ytick.color": INK,
        "xtick.labelsize": 7.5, "ytick.labelsize": 7.5,
        "legend.fontsize": 7.6, "axes.linewidth": .6,
        "lines.linewidth": 1.25, "lines.markersize": 3.7,
        "figure.facecolor": "white", "axes.facecolor": "white",
        "savefig.facecolor": "white", "savefig.transparent": False,
        "mathtext.fontset": "dejavusans", "axes.unicode_minus": True,
    })


def clean(ax):
    ax.spines[["right", "top"]].set_visible(False)
    ax.grid(axis="y", color=GRID, linewidth=.5)
    ax.set_axisbelow(True)
    ax.tick_params(length=2.8, width=.6, pad=2)


def save(fig, name, dpi, metrics):
    canvas_inches = [float(value) for value in fig.get_size_inches()]
    # Measure at export resolution, including figure-level legends and labels.
    # Crop the canvas rather than shrinking fonts or changing the panel layout.
    fig.set_dpi(dpi)
    fig.canvas.draw()
    padding_points = 2.0
    export_bounds = fig.get_tightbbox(fig.canvas.get_renderer()).padded(padding_points / 72)
    FIGURES.mkdir(parents=True, exist_ok=True)
    fig.savefig(FIGURES / name, dpi=dpi, bbox_inches=export_bounds, pad_inches=0)
    AUDIT["figures"][name] = {
        "width_inches": float(export_bounds.width),
        "height_inches": float(export_bounds.height), "dpi": dpi,
        "design_canvas_inches": canvas_inches,
        "export": "tight artist bounds at export DPI; labels and legends included",
        "padding_points": padding_points, **metrics}
    plt.close(fig)


def quality_panel(ax, group):
    markers = {1e-4: "o", 1e-3: "s", 1e-2: "^"}
    group = sorted(group, key=lambda r: float(r["relative_bound"]), reverse=True)
    assert len(group) == 3
    for cr_key, psnr_key, color, line, filled in (
            ("official_fsz_CR", "official_mean_PSNR_dB", NAVY, "--", False),
            ("fsz_hw_CR", "fsz_hw_mean_PSNR_dB", TEAL, "-", True)):
        x = [32 / float(r[cr_key]) for r in group]
        y = [float(r[psnr_key]) for r in group]
        ax.plot(x, y, color=color, linestyle=line, zorder=2)
        for r, xx, yy in zip(group, x, y):
            ax.plot(xx, yy, marker=markers[float(r["relative_bound"])], color=color,
                    markerfacecolor=color if filled else "white", markeredgewidth=.85,
                    markersize=3.8, zorder=3)
    ax.set_ylim(40, 115)
    ax.set_yticks([40, 60, 80, 100])
    ax.xaxis.set_major_locator(MaxNLocator(3))
    ax.margins(x=.14)
    ax.set_xlabel("Bits/value", labelpad=1.5)
    clean(ax)


def field_panel(ax, suite, rows):
    group = [r for r in rows if r["dataset"] == suite]
    expected_count = {"exaalt": 18, "hurricane": 39, "nyx": 18}[suite]
    assert len(group) == expected_count
    for key, color, offset, mean_marker, field_marker in (
            ("aggregate_kernel_input_GBps", TEAL, -.12, "D", "o"),
            ("resident_host_input_GBps", NAVY, .12, "s", "^")):
        means = []
        for xx, bound in enumerate(BOUNDS):
            vals = [float(r[key]) for r in group if float(r["relative_bound"]) == bound]
            assert len(vals) == expected_count // 3
            jitter = np.linspace(-.065, .065, len(vals))
            ax.scatter(xx + offset + jitter, vals, color=color, marker=field_marker,
                       s=8, alpha=.42, edgecolors="white", linewidths=.15, zorder=3)
            means.append(np.mean(vals))
        ax.plot(np.arange(3) + offset, means, color=color, marker=mean_marker,
                markersize=3.8, linewidth=1.15, markeredgecolor="white",
                markeredgewidth=.4, zorder=4)
    ax.set(xlim=(-.35, 2.35), ylim=(0, 145), yticks=[0, 40, 80, 120])
    ax.set_xticks(range(3), [r"$10^{-4}$", r"$10^{-3}$", r"$10^{-2}$"])
    clean(ax)


def load_quality_data():
    quality_rows = table(RESULTS / "quality.tsv")
    assert len(quality_rows) == 75
    quality = []
    for suite in SUITES:
        for bound in BOUNDS:
            group = [r for r in quality_rows if r["dataset"] == suite
                     and float(r["relative_bound"]) == bound]
            assert len(group) == {"exaalt": 6, "hurricane": 13, "nyx": 6}[suite]
            assert all(r["computed_local_matches_board"] == "True" for r in group)
            assert all(int(r["flowsz_bound_violations"]) == 0 for r in group)
            assert all(math.isfinite(float(r[k])) for r in group
                       for k in ("official_psnr_db", "flowsz_psnr_db"))
            raw = sum(int(r["input_bytes"]) for r in group)
            quality.append({"dataset": suite, "relative_bound": bound,
                "official_fsz_CR": raw / sum(int(r["official_compressed_bytes"]) for r in group),
                "fsz_hw_CR": raw / sum(int(r["flowsz_compressed_bytes"]) for r in group),
                "official_mean_PSNR_dB": np.mean([float(r["official_psnr_db"]) for r in group]),
                "fsz_hw_mean_PSNR_dB": np.mean([float(r["flowsz_psnr_db"]) for r in group])})
    fields = full_field_rows()
    # The complete hardware output is independently decoded in this campaign.
    # Encoded sizes must also agree with the separately retained quality table.
    observed = {(r["dataset"], r["field"], float(r["relative_bound"])): r for r in fields}
    for r in quality_rows:
        matched = observed[(r["dataset"], r["field"], float(r["relative_bound"]))]
        assert int(r["flowsz_compressed_bytes"]) == int(matched["compressed_bytes_first_pass"])
    return quality, fields




def load_scaling_data():
    sweep = table(RESULTS / "clock_scaling.tsv")
    multi = table(RESULTS / "scaling.tsv")
    assert [int(r["frequency_mhz"]) for r in sweep] == [100, 200, 300, 350]
    assert [int(r["cores"]) for r in multi] == [1, 2, 4, 8]
    for row in multi:
        assert abs(int(row["cores"])*int(row["clock_mhz"])*.064 - float(row["raw_ceiling_GBps"])) < .001
    return sweep, multi


def scaling_panels(axes, sweep, multi, labels=("(a)", "(b)"), compact=False):
    ceiling_style = dict(color=GRAY, linestyle="--", linewidth=1.1)
    x = np.array([int(r["frequency_mhz"]) for r in sweep])
    axes[0].plot(x, x*.064, **ceiling_style)
    axes[0].plot(x, [float(r["kernel_GBps"]) for r in sweep], color=TEAL,
                 marker="o", markersize=3.5, linewidth=1.25)
    axes[0].plot(x, [float(r["resident_GBps"]) for r in sweep], color=NAVY,
                 marker="x", markersize=4, linestyle=":", linewidth=.95)
    axes[0].plot(x, [float(r["transfer_inclusive_64frame_GBps"]) for r in sweep],
                 color=ORANGE, marker="s", markersize=3.2, linewidth=1.2)
    axes[0].set(xlim=(85, 367), ylim=(0, 25), xticks=x, yticks=[0, 10, 20],
                xlabel="Clock (MHz)", ylabel="Throughput (GB/s)")
    positions = np.arange(4)
    axes[1].bar(positions-.16, [float(r["kernel_GBps"]) for r in multi],
                width=.29, color=TEAL, edgecolor=TEAL, linewidth=.5, zorder=3)
    axes[1].bar(positions+.16, [float(r["resident_GBps"]) for r in multi],
                width=.29, color="white", edgecolor=NAVY,
                hatch="////", linewidth=.7, zorder=3)
    axes[1].plot(positions, [float(r["raw_ceiling_GBps"]) for r in multi], **ceiling_style)
    axes[1].set(xlim=(-.5, 3.5), ylim=(0, 155), yticks=[0, 50, 100, 150],
                xlabel="Cores / clock (MHz)")
    separator = " / " if compact else "\n"
    axes[1].set_xticks(positions, [f"{r['cores']}{separator}{r['clock_mhz']}" for r in multi])
    for i, ax in enumerate(axes):
        clean(ax)
        ax.set_title(f"{labels[i]} " + ["Single core", "Multicore"][i], loc="left")


def scaling_legend():
    return [(Line2D([], [], color=TEAL, marker="o", markersize=3.3),
                Patch(facecolor=TEAL, edgecolor=TEAL)),
               (Line2D([], [], color=NAVY, marker="x", markersize=3.5, linestyle=":"),
                Patch(facecolor="white", edgecolor=NAVY, hatch="////")),
               Line2D([], [], color=ORANGE, marker="s", markersize=3.2),
               Line2D([], [], color=GRAY, linestyle="--", linewidth=1.1)]




def combined_results(dpi, quality, fields, sweep, multi):
    """Eight unchanged data panels arranged as 3 + 3 + 2 compact rows."""
    fig = plt.figure(figsize=(6, 3.85))
    quality_axes, field_axes = [], []
    for row, bottom in enumerate((.75, .405)):
        for col, suite in enumerate(SUITES):
            ax = fig.add_axes([.095 + col * .315, bottom, .26, .17])
            ax.set_title(f"({chr(97 + row*3 + col)}) {NAMES[suite]}", loc="left")
            if row == 0:
                quality_panel(ax, [r for r in quality if r["dataset"] == suite])
                quality_axes.append(ax)
            else:
                field_panel(ax, suite, fields)
                field_axes.append(ax)
            if col != 0:
                ax.tick_params(labelleft=False)
    quality_axes[0].set_ylabel("PSNR (dB)", labelpad=3)
    field_axes[0].set_ylabel("Throughput (GB/s)", labelpad=3)
    field_axes[1].set_xlabel("Relative error bound", labelpad=1.5)

    # Leave one compact legend line immediately above the scaling row.
    scaling_axes = [fig.add_axes([.095, .05, .389, .17]),
                    fig.add_axes([.596, .05, .389, .17])]
    scaling_panels(scaling_axes, sweep, multi, labels=("(g)", "(h)"), compact=True)
    for ax in scaling_axes:
        ax.xaxis.labelpad = 1.5

    bound_markers = {1e-4: "o", 1e-3: "s", 1e-2: "^"}
    quality_handles = [Line2D([], [], color=NAVY, linestyle="--", label="Official FSZ"),
                       Line2D([], [], color=TEAL, label="FlowSZ")]
    quality_handles += [Line2D([], [], color=INK, marker=bound_markers[b], linestyle="none",
                               markersize=3.5, label=rf"$10^{{{int(np.log10(b))}}}$")
                        for b in BOUNDS]
    fig.legend(handles=quality_handles, loc="upper center", bbox_to_anchor=(.54, 1.04),
               ncol=5, frameon=False, handlelength=1.7, handletextpad=.45, columnspacing=1.5)
    # Each throughput row has its own key: field means above (d-f), and
    # scaling curves/bars above (g-h). PCIe and ceilings belong only to (g-h).
    field_handles = [Line2D([], [], color=TEAL, marker="D", markersize=3.5),
                     Line2D([], [], color=NAVY, marker="s", markersize=3.5)]
    field_legend = fig.legend(handles=field_handles, labels=["Kernel", "Resident"],
               loc="center", bbox_to_anchor=(.54, .645), ncol=2, frameon=False,
               handlelength=1.7, columnspacing=1.8, handletextpad=.45)
    scaling_key = fig.legend(handles=scaling_legend(),
               labels=["Kernel", "Resident", "PCIe-inclusive", "Input ceiling"],
               handler_map={tuple: HandlerTuple(ndivide=None, pad=.25)},
               loc="center", bbox_to_anchor=(.54, .293), ncol=4, frameon=False,
               handlelength=2.1, columnspacing=1.05, handletextpad=.45)
    # Guard the row association and spacing, including real rendered text extents.
    fig.set_dpi(dpi)
    fig.canvas.draw()
    renderer = fig.canvas.get_renderer()
    field_legend_box = field_legend.get_window_extent(renderer)
    scaling_legend_box = scaling_key.get_window_extent(renderer)
    for ax in field_axes:
        assert field_legend_box.y0 > ax._left_title.get_window_extent(renderer).y1
    for ax in scaling_axes:
        assert scaling_legend_box.y0 > ax._left_title.get_window_extent(renderer).y1
    assert scaling_legend_box.y1 < field_axes[1].xaxis.label.get_window_extent(renderer).y0
    save(fig, "fig04_combined_results.png", dpi, {
        "layout": "3 rows: 3 rate-distortion panels; 3 full-field throughput panels; 2 scaling panels",
        "panel_labels": [chr(97 + index) for index in range(8)],
        "legend_scope": "row 1: quality; row 2: full-field Kernel/Resident; row 3: scaling Kernel/Resident/PCIe-inclusive/Input ceiling",
        "row_legend_labels": [[text.get_text() for text in legend.get_texts()]
                              for legend in fig.legends],
        "row_legend_spacing_checked": True,
    })


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dpi", type=int, default=600)
    args = parser.parse_args()
    if args.dpi < 150:
        parser.error("Use at least 150 dpi (600 recommended).")
    style()
    quality, fields = load_quality_data()
    sweep, multi = load_scaling_data()
    combined_results(args.dpi, quality, fields, sweep, multi)
    AUDIT["matplotlib_version"] = matplotlib.__version__
    AUDIT["numpy_version"] = np.__version__
    AUDIT["generator_sha256"] = hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
    (FIGURES / "plot_provenance.json").write_text(json.dumps(AUDIT, indent=2) + "\n")
    print("Created the combined results figure in evaluation/generated/plots.")


if __name__ == "__main__":
    main()
