@Component
export struct StatusTag {
  @Prop text: string = '';
  @Prop tone: string = 'mute';

  build() {
    Text(this.text)
      .fontSize(12)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.tone === 'warn' ? $r('app.color.warn') : this.tone === 'ok' ? $r('app.color.ok') :
        this.tone === 'info' ? $r('app.color.primary') : $r('app.color.text_secondary'))
      .backgroundColor(this.tone === 'warn' ? $r('app.color.warn_soft') : this.tone === 'ok' ? $r('app.color.ok_soft') :
        this.tone === 'info' ? $r('app.color.primary_soft') : $r('app.color.line'))
      .borderRadius(4)
      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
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
          .width(64)
          .height(40)
          .textAlign(TextAlign.Start)
          .onClick(() => {
            this.onBack();
          })
      } else {
        Row().width(64).height(40)
      }
      Text(this.title)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row().width(64).height(40)
    }
    .width('100%')
    .height(56)
    .padding({ left: 12, right: 12 })
    .alignItems(VerticalAlign.Center)
    .backgroundColor($r('app.color.card_bg'))
    .border({ width: { bottom: 0.5 }, color: $r('app.color.line') })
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
        .textAlign(TextAlign.Center)
      if (this.action.length > 0) {
        Button(this.action)
          .height(40)
          .fontSize(14)
          .borderRadius(20)
          .margin({ top: 16 })
          .backgroundColor($r('app.color.primary'))
          .onClick(() => {
            this.onAction();
          })
      }
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .padding({ left: 24, right: 24, bottom: 24 })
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
