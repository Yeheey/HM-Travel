import { AppMessage } from '../model/Types';
import { AppStore } from '../domain/Store';
import { PageHeader } from './Widgets';

@Component
export struct MessageView {
  @ObjectLink store: AppStore;
  @State category: string = '全部';
  private categories: string[] = ['全部', '审批', '报销', '系统'];

  build() {
    Column() {
      PageHeader({
        title: '消息',
        onBack: (): void => {
          this.store.back();
        }
      })
      Row() {
        ForEach(this.categories, (item: string) => {
          Text(item)
            .fontSize(13)
            .margin({ right: 8 })
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .borderRadius(12)
            .fontColor(this.category === item ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
            .backgroundColor(this.category === item ? $r('app.color.primary') : $r('app.color.card_bg'))
            .onClick(() => {
              this.category = item;
            })
        }, (item: string) => item)
        Blank()
        Text('全部已读').fontSize(13).fontColor($r('app.color.primary')).onClick(() => {
          this.readAll();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16 })
      List({ space: 8 }) {
        ForEach(this.rows(), (item: AppMessage) => {
          ListItem() {
            Column() {
              Text(item.title)
                .fontSize(15)
                .fontWeight(item.read ? FontWeight.Normal : FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
                .width('100%')
              Text(item.body).fontSize(12).fontColor($r('app.color.text_secondary')).margin({ top: 4 }).width('100%')
              Text(item.time).fontSize(11).fontColor($r('app.color.text_secondary')).margin({ top: 4 })
            }
            .width('100%')
            .padding(12)
            .backgroundColor($r('app.color.card_bg'))
            .borderRadius(16)
            .border({ width: 1, color: $r('app.color.line') })
            .onClick(() => {
              this.open(item);
            })
          }
        }, (item: AppMessage) => item.id)
      }
      .layoutWeight(1)
      .padding({ left: 16, right: 16, top: 8 })
    }
    .width('100%')
    .height('100%')
  }

  private rows(): AppMessage[] {
    const list: AppMessage[] = [];
    for (let i = 0; i < this.store.messages.length; i++) {
      const item = this.store.messages[i];
      if (item.userId !== this.store.userId) {
        continue;
      }
      if (this.category !== '全部' && item.category !== this.category) {
        continue;
      }
      list.push(item);
    }
    return list;
  }

  private readAll(): void {
    for (let i = 0; i < this.store.messages.length; i++) {
      const item = this.store.messages[i];
      if (item.userId === this.store.userId && (this.category === '全部' || item.category === this.category)) {
        item.read = true;
      }
    }
    this.store.touch();
  }

  private open(item: AppMessage): void {
    item.read = true;
    this.store.touch();
    if (item.docType === 'expense') {
      this.store.openExpense(item.docId);
      return;
    }
    if (item.docType === 'change') {
      const change = this.store.findChange(item.docId);
      if (change !== null) {
        this.store.openTrip(change.tripId);
      }
      return;
    }
    if (item.docId.length > 0) {
      this.store.openTrip(item.docId);
    }
  }
}
