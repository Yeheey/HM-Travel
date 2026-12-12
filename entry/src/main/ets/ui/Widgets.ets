@Component
export struct StatusTag {
  @Prop text: string = '';
  @Prop tone: string = 'mute';

  build() {
    Text(this.text)
      .fontSize(12)
      .fontColor(this.tone === 'warn' ? $r('app.color.warn') : this.tone === 'ok' ? $r('app.color.ok') :
        this.tone === 'info' ? $r('app.color.primary') : $r('app.color.text_secondary'))
      .backgroundColor(this.tone === 'warn' ? $r('app.color.warn_soft') : this.tone === 'ok' ? $r('app.color.ok_soft') :
        this.tone === 'info' ? $r('app.color.primary_soft') : $r('app.color.line'))
      .borderRadius(10)
      .padding({ left: 8, right: 8, top: 2, bottom: 2 })
  }
}

@Component
export struct PageHeader {
  @Prop title: string = '';
  @Prop showBack: boolean = true;
  onBack: () => void = (): void => {
  };

  build() {
    Row() {
      if (this.showBack) {
        Text('返回')
          .fontSize(16)
          .fontColor($r('app.color.primary'))
          .width(48)
          .onClick(() => {
            this.onBack();
          })
      }
      Text(this.title)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .height(52)
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
  }
}

@Component
export struct EmptyHint {
  @Prop text: string = '';
  @Prop action: string = '';
  onAction: () => void = (): void => {
  };

  build() {
    Column() {
      Text(this.text)
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: 48 })
      if (this.action.length > 0) {
        Button(this.action)
          .margin({ top: 16 })
          .backgroundColor($r('app.color.primary'))
          .onClick(() => {
            this.onAction();
          })
      }
    }
    .width('100%')
  }
}

@Component
export struct SectionCard {
  @Prop title: string = '';

  build() {
    Text(this.title)
      .fontSize(13)
      .fontColor($r('app.color.text_secondary'))
      .margin({ left: 16, top: 16, bottom: 8 })
  }
}
