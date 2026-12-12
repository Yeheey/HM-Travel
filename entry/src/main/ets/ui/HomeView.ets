import { TravelEngine } from '../domain/Engine';
import { AppStore } from '../domain/Store';
import { money } from '../domain/Format';
import { hasRole, tripStatusLabel } from '../data/Catalog';
import { RoleCode } from '../data/Rules';
import { Trip, User } from '../model/Types';
import { FitFrame } from './Theme';

@Component
export struct HomeView {
  @ObjectLink store: AppStore;

  build() {
    FitFrame() {
      Scroll() {
        Column() {
          Text(`${this.store.revision}`)
            .width(0)
            .height(0)
          this.header()
          this.todoRow()
          this.quickRow()
          this.ongoing()
          this.recent()
        }
        .width('100%')
        .padding({ bottom: 24 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
    }
  }

  @Builder
  header() {
    Row() {
      Column() {
        Text(this.greet())
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
        Text(this.userName())
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Stack() {
        Text('消息')
          .fontSize(14)
          .fontColor($r('app.color.primary'))
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor($r('app.color.primary_soft'))
          .borderRadius(14)
          .onClick(() => {
            this.store.push('message', '');
          })
        if (this.unread() > 0 && this.store.notifyBadge) {
          Text(`${this.unread()}`)
            .fontSize(10)
            .fontColor($r('app.color.on_primary'))
            .backgroundColor($r('app.color.danger'))
            .borderRadius(8)
            .padding({ left: 4, right: 4 })
            .position({ x: '70%', y: -4 })
        }
      }
      .width(64)
      .height(32)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12 })
  }

  @Builder
  todoRow() {
    Row() {
      this.todoCard('待我审批', this.count().approve, () => {
        this.store.push('approval', '');
      })
      this.todoCard('被驳回', this.count().rejected, () => {
        this.store.tripFilter = '已驳回';
        this.store.tab = 1;
        this.store.touch();
      })
      this.todoCard('待报销', this.count().reimburse, () => {
        this.store.tab = 2;
        this.store.expenseFilter = '全部';
        this.store.touch();
      })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16 })
    if (this.showFinance()) {
      Row() {
        this.todoCard('待审核', this.count().finance, () => {
          this.store.tab = 2;
          this.store.expenseFilter = '待我审核';
          this.store.touch();
        })
        this.todoCard('待打款', this.count().pay, () => {
          this.store.tab = 2;
          this.store.expenseFilter = '待打款';
          this.store.touch();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8 })
    }
  }

  @Builder
  todoCard(title: string, value: number, action: () => void) {
    Column() {
      Text(`${value}`)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.primary'))
      Text(title)
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: 4 })
    }
    .layoutWeight(1)
    .height(84)
    .margin({ right: 8 })
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .border({ width: 1, color: $r('app.color.line') })
    .justifyContent(FlexAlign.Center)
    .onClick(action)
  }

  @Builder
  quickRow() {
    Row() {
      Button('出差申请')
        .layoutWeight(1)
        .height(44)
        .fontSize(16)
        .borderRadius(22)
        .backgroundColor($r('app.color.primary'))
        .onClick(() => {
          this.createTrip(false);
        })
      Button('补申请')
        .layoutWeight(1)
        .height(44)
        .fontSize(16)
        .borderRadius(22)
        .margin({ left: 8 })
        .backgroundColor($r('app.color.primary_soft'))
        .fontColor($r('app.color.primary'))
        .onClick(() => {
          this.createTrip(true);
        })
      Button('去报销')
        .layoutWeight(1)
        .height(44)
        .fontSize(16)
        .borderRadius(22)
        .margin({ left: 8 })
        .backgroundColor($r('app.color.ok'))
        .onClick(() => {
          this.store.tab = 2;
          this.store.expenseFilter = '全部';
          this.store.touch();
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16 })
  }

  @Builder
  ongoing() {
    Text('进行中的出差')
      .fontSize(16)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.text_primary'))
      .margin({ left: 16, top: 20, bottom: 8 })
    if (this.ongoingTrips().length === 0) {
      Text('当前没有待出行或进行中的出差')
        .fontSize(13)
        .fontColor($r('app.color.text_secondary'))
        .margin({ left: 16 })
    }
    ForEach(this.ongoingTrips(), (trip: Trip) => {
      this.tripRow(trip);
    }, (trip: Trip) => trip.id)
  }

  @Builder
  tripRow(trip: Trip) {
    Column() {
      Row() {
        Text(trip.reason)
          .fontSize(15)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(tripStatusLabel(trip.status))
          .fontSize(12)
          .fontColor($r('app.color.primary'))
      }
      .width('100%')
      Text(`${trip.startDate} 至 ${trip.endDate} · ¥${money(trip.total)}`)
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: 6 })
    }
    .width('100%')
    .padding(14)
    .margin({ left: 16, right: 16, bottom: 8 })
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .border({ width: 1, color: $r('app.color.line') })
    .onClick(() => {
      this.store.openTrip(trip.id);
    })
  }

  @Builder
  recent() {
    Text('最近动态')
      .fontSize(16)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.text_primary'))
      .margin({ left: 16, top: 12, bottom: 8 })
    if (this.myMessages().length === 0) {
      Text('还没有新消息')
        .fontSize(13)
        .fontColor($r('app.color.text_secondary'))
        .margin({ left: 16 })
    }
    ForEach(this.myMessages(), (title: string, index: number) => {
      Text(title)
        .fontSize(13)
        .fontColor($r('app.color.text_primary'))
        .margin({ left: 16, right: 16, bottom: 8 })
        .width('92%')
    }, (title: string, index: number) => `${index}${title}`)
  }

  private greet(): string {
    const user = this.store.currentUser();
    if (user === null) {
      return '';
    }
    return `${user.department} · ${user.job}`;
  }

  private userName(): string {
    const user = this.store.currentUser();
    return user === null ? '' : user.name;
  }

  private count() {
    const user = this.store.currentUser();
    if (user === null) {
      return TravelEngine.counts(this.store, new User());
    }
    return TravelEngine.counts(this.store, user);
  }

  private unread(): number {
    let total = 0;
    for (let i = 0; i < this.store.messages.length; i++) {
      const item = this.store.messages[i];
      if (item.userId === this.store.userId && !item.read) {
        total++;
      }
    }
    return total;
  }

  private showFinance(): boolean {
    const user = this.store.currentUser();
    if (user === null) {
      return false;
    }
    return hasRole(user, RoleCode.finance) || hasRole(user, RoleCode.cashier);
  }

  private ongoingTrips(): Trip[] {
    const list: Trip[] = [];
    for (let i = 0; i < this.store.trips.length; i++) {
      const trip = this.store.trips[i];
      if (trip.applicantId !== this.store.userId) {
        continue;
      }
      if (trip.status === 'wait_go' || trip.status === 'traveling' || trip.status === 'changing') {
        list.push(trip);
      }
      if (list.length >= 3) {
        return list;
      }
    }
    return list;
  }

  private myMessages(): string[] {
    const list: string[] = [];
    for (let i = 0; i < this.store.messages.length; i++) {
      const item = this.store.messages[i];
      if (item.userId === this.store.userId) {
        list.push(`${item.time.substring(5, 16)}  ${item.title}`);
      }
      if (list.length >= 5) {
        return list;
      }
    }
    return list;
  }

  private createTrip(supplement: boolean): void {
    const result = TravelEngine.createTrip(this.store, this.store.userId, supplement);
    if (!result.ok) {
      this.store.tell(result.message);
      return;
    }
    this.store.push('tripForm', result.dataId);
  }
}
