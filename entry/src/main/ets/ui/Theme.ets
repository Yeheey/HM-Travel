/** 页面可用宽度小于 600vp 用底栏，达到 840vp 出差/报销左右分栏。 */
export function railWidth(windowWidth: number): number {
  if (windowWidth >= 840) {
    return 196;
  }
  if (windowWidth >= 600) {
    return 96;
  }
  return 0;
}

export function masterWidth(windowWidth: number): number {
  const rest = windowWidth - railWidth(windowWidth);
  const width = rest * 0.4;
  if (width < 300) {
    return 300;
  }
  if (width > 420) {
    return 420;
  }
  return width;
}

export function formMax(windowWidth: number): number {
  if (windowWidth >= 1200) {
    return 960;
  }
  if (windowWidth >= 840) {
    return 800;
  }
  if (windowWidth <= 0) {
    return 360;
  }
  return windowWidth;
}

@Builder
function emptyFitContent() {
}

@Component
export struct FitFrame {
  @BuilderParam content: () => void = emptyFitContent;
  @State pane: number = 0;

  build() {
    Column() {
      Column() {
        this.content();
      }
      .width('100%')
      .height('100%')
      .constraintSize({ maxWidth: this.cap() })
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Center)
    .onAreaChange((_old: Area, neu: Area) => {
      if (typeof neu.width === 'number' && neu.width > 0 && neu.width !== this.pane) {
        this.pane = neu.width;
      }
    })
  }

  private cap(): number {
    if (this.pane >= 1200) {
      return 960;
    }
    if (this.pane >= 840) {
      return 800;
    }
    if (this.pane <= 0) {
      return 2000;
    }
    return this.pane;
  }
}
