import * as Surface from "kryon/host/surface";
import * as State from "filename_state";
import * as NativeScroll from "kryon/scroll";
import { Session } from "kryon/session";
import { Rectangle } from "kryon/geometry";
import { TreeRootBounds } from "kryon/tree";
import { KeyboardTake } from "kryon/tree_input";
import { KeyTab, KeyEscape } from "kryon/input_protocol";
import { Box } from "kryon/tsx/box";
import { Button } from "kryon/tsx/button";
import { Text } from "kryon/tsx/text";
import { TextField } from "kryon/tsx/text_field";
import { Scroll } from "kryon/tsx/scroll";

function Draw(frame: Surface.Frame): void {
    const columnWidth: float32 = 180.0;
    const rowHeight: float32 = 24.0;
    const headerHeight: float32 = 26.0;
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    <Box session={session} props={{key: u64(1), bounds: bounds,
        fill: {r: u8(242), g: u8(244), b: u8(248), a: u8(255)}}}/>;
    let key = KeyboardTake(session);
    if (key === KeyTab && State.ExpandPath()) {
        key = s32(0);
    } else if (key === KeyEscape) {
        State.Cancel();
        return;
    }
    const input = State.FrameInput(session, key);
    const bottomHeight: float32 = 82.0;
    const columns: Rectangle = {x: bounds.x + 8.0, y: bounds.y + 8.0,
        width: bounds.width - 16.0, height: bounds.height - bottomHeight - 14.0};
    if (columns.width > 32.0 && columns.height > 40.0) {
        <Box session={session} props={{key: u64(2), bounds: columns,
            fill: {r: u8(224), g: u8(228), b: u8(235), a: u8(255)}}}/>;
        const totalWidth = s32(float32(State.ColumnCount() + s64(1)) * columnWidth);
        let clickedColumn: s64 = s64(-1);
        let clickedRow: s32 = s32(-1);
        Scroll({session: session, props: {key: u64(3), bounds: columns,
            horizontal: true, content_width: totalWidth,
            scroll_offset: State.ScrollX(totalWidth, columns.width),
            immediate_wheel: true, manual_scroll: true},
            children: (horizontal: NativeScroll.ScrollResult): void => {
                State.SetScrollX(horizontal.scroll_offset);
                for (let column: s64 = s64(0); column < State.ColumnCount(); column += s64(1)) {
                    const left = horizontal.content.x + float32(column) * columnWidth;
                    const top = horizontal.viewport.y;
                    const base = u64(s64(1000) + column * s64(10000));
                    <Box session={session} props={{key: base,
                        bounds: {x: left, y: top, width: columnWidth - 2.0, height: horizontal.viewport.height},
                        fill: {r: u8(255), g: u8(255), b: u8(255), a: u8(255)}}}/>;
                    <Box session={session} props={{key: base + u64(1),
                        bounds: {x: left, y: top, width: columnWidth - 2.0, height: headerHeight},
                        fill: {r: u8(24), g: u8(28), b: u8(38), a: u8(255)}}}/>;
                    <Text session={session} props={{key: base + u64(2),
                        bounds: {x: left + 6.0, y: top + 4.0, width: columnWidth - 14.0, height: headerHeight - 6.0},
                        text: State.Title(column)}}/>;
                    const list: Rectangle = {x: left, y: top + headerHeight,
                        width: columnWidth - 2.0, height: horizontal.viewport.height - headerHeight};
                    if (list.height > 8.0) {
                        Scroll({session: session, props: {key: base + u64(3), bounds: list,
                            content_height: s32(float32(State.RowCount(column)) * rowHeight),
                            scroll_offset: State.ScrollY(column), immediate_wheel: true, manual_scroll: true},
                            children: (vertical: NativeScroll.ScrollResult): void => {
                                State.SetScrollY(column, vertical.scroll_offset);
                                for (let row: s64 = s64(0); row < State.RowCount(column); row += s64(1)) {
                                    const y = vertical.content.y + float32(row) * rowHeight;
                                    if (y + rowHeight < vertical.viewport.y ||
                                        y > vertical.viewport.y + vertical.viewport.height) { continue; }
                                    const rowBounds: Rectangle = {x: vertical.viewport.x, y: y,
                                        width: vertical.viewport.width, height: rowHeight};
                                    if (State.Selected(column, row)) {
                                        <Box session={session} props={{key: base + u64(10) + u64(row) * u64(2),
                                            bounds: rowBounds,
                                            fill: {r: u8(52), g: u8(114), b: u8(204), a: u8(255)}}}/>;
                                    }
                                    if (Button({session: session, props: {key: base + u64(11) + u64(row) * u64(2),
                                        bounds: rowBounds, label: State.RowName(column, row)}})) {
                                        clickedColumn = column;
                                        clickedRow = s32(row);
                                    }
                                }
                            }});
                    }
                }
            }});
        if (clickedColumn >= s64(0)) {
            State.ClickEntry(clickedColumn, clickedRow);
            if (State.accepted) { return; }
        }
    }
    const filterY = bounds.y + bounds.height - bottomHeight;
    <Text session={session} props={{key: u64(10),
        bounds: {x: bounds.x + 8.0, y: filterY + 6.0, width: 52.0, height: 24.0},
        text: "Filter:", size: s32(14)}}/>;
    const filter = TextField({session: session, state: nativeRef(State.filter_field),
        props: {key: u64(11), focus_id: s32(11),
            bounds: {x: bounds.x + 62.0, y: filterY, width: bounds.width - 70.0, height: 32.0},
            placeholder: "Glob patterns (e.g. *.zi *.b)", max_bytes: s32(511), input: input}});
    if (filter.committed) { State.FilterChanged(); }
    const pathY = filterY + 40.0;
    const path = TextField({session: session, state: nativeRef(State.path_field),
        props: {key: u64(12), focus_id: s32(12),
            bounds: {x: bounds.x + 8.0, y: pathY, width: bounds.width - 178.0, height: 32.0},
            placeholder: "File path", max_bytes: s32(1023), capture_tab: true, input: input}});
    if (path.changed) { State.PathChanged(); }
    if (path.committed) { State.Accept(); return; }
    if (Button({session: session, props: {key: u64(13),
        bounds: {x: bounds.x + bounds.width - 162.0, y: pathY, width: 74.0, height: 32.0},
        label: "OK"}})) { State.Accept(); return; }
    if (Button({session: session, props: {key: u64(14),
        bounds: {x: bounds.x + bounds.width - 82.0, y: pathY, width: 74.0, height: 32.0},
        label: "Cancel"}})) { State.Cancel(); }
}

export function main(): s32 {
    return State.Run(Draw);
}
