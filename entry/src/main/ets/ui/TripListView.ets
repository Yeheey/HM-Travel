import { TravelEngine } from '../domain/Engine';
import { AppStore } from '../domain/Store';
import { money } from '../domain/Format';
import { statusTone, tripStatusLabel } from '../data/Catalog';
import { Trip } from '../model/Types';
import { EmptyHint, StatusTag } from './Widgets';
import { FitFrame } from './Theme';

@Component
export struct TripListView {
  @ObjectLink store: AppStore;
  @State keyword: string = '';
  @State filter: string = '全部';
  @State page: number = 1;
  private filters: string[] = ['全部', '草稿', '审批中', '已驳回', '待出行', '出差中', '已结束', '已结清', '已取消'];

  aboutToAppear(): void {
    if (this.store.tripFilter.length > 0) {
      this.filter = this.store.tripFilter;
    }
  }

  build() {
    FitFrame() {
    Column() {
      Text(`${this.store.revision}`)
        .width(0)
        .height(0)
      Row() {
        Text('出差')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
        Text('新建')
          .fontSize(15)
          .fontColor($r('app.color.on_primary'))
          .backgroundColor($r('app.color.primary'))
          .borderRadius(14)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .onClick(() => {
            this.startTrip(false);
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8 })
      Row() {
        TextInput({ text: this.keyword, placeholder: '搜索单号、城市、事由' })
          .layoutWeight(1)
          .height(44)
          .fontSize(15)
          .borderRadius(22)
          .backgroundColor($r('app.color.card_bg'))
          .padding({ left: 12, right: 12 })
          .onChange((value: string) => {
            this.keyword = value;
            this.page = 1;
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12 })
      Scroll() {
        Row() {
          ForEach(this.filters, (item: string) => {
            Text(item)
              .fontSize(13)
              .fontColor(this.filter === item ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
              .backgroundColor(this.filter === item ? $r('app.color.primary') : $r('app.color.card_bg'))
              .borderRadius(14)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .margin({ right: 8 })
              .onClick(() => {
                this.filter = item;
                this.store.tripFilter = item;
                this.page = 1;
              })
          }, (item: string) => item)
        }
        .padding({ left: 16, right: 16, top: 10, bottom: 8 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .height(46)
      if (this.visible().length === 0) {
        EmptyHint({
          text: '还没有符合条件的出差申请',
          action: '新建申请',
          onAction: (): void => {
            this.startTrip(false);
          }
        })
      } else {
        List({ space: 8 }) {
          ForEach(this.visible(), (trip: Trip) => {
            ListItem() {
              this.card(trip)
            }
          }, (trip: Trip) => trip.id)
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 16, right: 16 })
        .onReachEnd(() => {
          this.page = this.page + 1;
        })
      }
    }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  card(trip: Trip) {
    Column() {
      Row() {
        Text(trip.no.length === 0 ? '草稿未编号' : trip.no)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .layoutWeight(1)
        StatusTag({ text: tripStatusLabel(trip.status), tone: statusTone(trip.status) })
        if (trip.overStandard) {
          Text('超标')
            .fontSize(12)
            .fontColor($r('app.color.warn'))
            .margin({ left: 6 })
        }
      }
      .width('100%')
      Text(trip.reason.length === 0 ? '未填写事由' : trip.reason)
        .fontSize(16)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 6 })
        .width('100%')
      Text(`${this.route(trip)}  ${trip.startDate} 至 ${trip.endDate}`)
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: 6 })
      Row() {
        Text(`¥${money(trip.total)}`)
          .fontSize(14)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
        if (trip.status === 'pending' || trip.status === 'changing') {
          Text(this.handler(trip))
            .fontSize(12)
            .fontColor($r('app.color.primary'))
        }
        if (trip.status === 'draft' || trip.status === 'withdrawn') {
          Text('删除')
            .fontSize(12)
            .fontColor($r('app.color.danger'))
            .onClick(() => {
              const result = TravelEngine.deleteTrip(this.store, this.store.userId, trip.id);
              this.store.tell(result.message);
            })
        }
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .border({ width: 1, color: $r('app.color.line') })
    .onClick(() => {
      if (trip.status === 'draft' || trip.status === 'rejected' || trip.status === 'withdrawn') {
        this.store.push('tripForm', trip.id);
        return;
      }
      this.store.openTrip(trip.id);
    })
  }

  private visible(): Trip[] {
    const list: Trip[] = [];
    const key = this.keyword.trim();
    for (let i = 0; i < this.store.trips.length; i++) {
      const trip = this.store.trips[i];
      if (trip.applicantId !== this.store.userId) {
        continue;
      }
      if (!this.matchFilter(trip) || !this.matchKey(trip, key)) {
        continue;
      }
      list.push(trip);
    }
    list.sort((a: Trip, b: Trip) => {
      if (a.updatedAt === b.updatedAt) {
        return 0;
      }
      return a.updatedAt < b.updatedAt ? 1 : -1;
    });
    const size = this.page * 20;
    if (list.length <= size) {
      return list;
    }
    const pageList: Trip[] = [];
    for (let i = 0; i < size; i++) {
      pageList.push(list[i]);
    }
    return pageList;
  }

  private matchFilter(trip: Trip): boolean {
    if (this.filter === '全部') {
      return true;
    }
    if (this.filter === '审批中') {
      return trip.status === 'pending' || trip.status === 'changing';
    }
    return tripStatusLabel(trip.status) === this.filter;
  }

  private matchKey(trip: Trip, key: string): boolean {
    if (key.length === 0) {
      return true;
    }
    if (trip.no.indexOf(key) >= 0 || trip.reason.indexOf(key) >= 0) {
      return true;
    }
    for (let i = 0; i < trip.segments.length; i++) {
      if (trip.segments[i].fromCity.indexOf(key) >= 0 || trip.segments[i].toCity.indexOf(key) >= 0) {
        return true;
      }
    }
    return false;
  }

  private route(trip: Trip): string {
    if (trip.segments.length === 0) {
      return '未填行程';
    }
    const first = trip.segments[0];
    const last = trip.segments[trip.segments.length - 1];
    return `${first.fromCity} → ${last.toCity}`;
  }

  private handler(trip: Trip): string {
    const task = this.store.currentTask(trip.status === 'changing' ? 'change' : 'trip', trip.id);
    if (task === null) {
      return '';
    }
    return `待${this.store.userName(task.assigneeId)}`;
  }

  private startTrip(supplement: boolean): void {
    const result = TravelEngine.createTrip(this.store, this.store.userId, supplement);
    if (!result.ok) {
      this.store.tell(result.message);
      return;
    }
    this.store.push('tripForm', result.dataId);
  }
}
