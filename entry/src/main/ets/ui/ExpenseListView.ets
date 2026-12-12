import { Expense } from '../model/Types';
import { expenseStatusLabel, hasRole, statusTone } from '../data/Catalog';
import { RoleCode } from '../data/Rules';
import { money } from '../domain/Format';
import { TravelEngine } from '../domain/Engine';
import { AppStore } from '../domain/Store';
import { Trip } from '../model/Types';
import { EmptyHint, StatusTag } from './Widgets';
import { FitFrame } from './Theme';

@Component
export struct ExpenseListView {
  @ObjectLink store: AppStore;
  @State filter: string = '全部';
  private baseFilters: string[] = ['全部', '草稿', '审批中', '已驳回', '财务审核中', '待打款', '已打款'];

  aboutToAppear(): void {
    if (this.store.expenseFilter.length > 0) {
      this.filter = this.store.expenseFilter;
    }
  }

  build() {
    FitFrame() {
    Column() {
      Text(`${this.store.revision}`).width(0).height(0)
      Text('报销')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .width('100%')
        .padding({ left: 16, top: 8 })
      Scroll() {
        Row() {
          ForEach(this.filters(), (item: string) => {
            Text(item)
              .fontSize(13)
              .margin({ right: 8 })
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(14)
              .fontColor(this.filter === item ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
              .backgroundColor(this.filter === item ? $r('app.color.primary') : $r('app.color.card_bg'))
              .onClick(() => {
                this.filter = item;
                this.store.expenseFilter = item;
              })
          }, (item: string) => item)
        }
        .padding({ left: 16, top: 10, bottom: 8 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .height(46)
      if (this.rows().length === 0) {
        EmptyHint({ text: '没有符合条件的报销单', action: '选择出差去报销', onAction: (): void => {
          this.store.tab = 1;
          this.store.tripFilter = '已结束';
          this.store.touch();
        } })
      } else {
        List({ space: 8 }) {
          ForEach(this.rows(), (item: Expense) => {
            ListItem() {
              this.card(item)
            }
          }, (item: Expense) => item.id)
        }
        .layoutWeight(1)
        .padding({ left: 16, right: 16 })
      }
    }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  card(item: Expense) {
    Column() {
      Row() {
        Text(item.no.length === 0 ? '报销草稿' : item.no)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .layoutWeight(1)
        StatusTag({ text: expenseStatusLabel(item.status, item.rejectRole), tone: this.tone(item) })
      }
      .width('100%')
      Text(this.tripTitle(item.tripId))
        .fontSize(15)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: 6 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(`申报 ¥${money(item.declareTotal)}  核准 ¥${money(item.approvedTotal)}`)
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: 6 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .border({ width: 1, color: $r('app.color.line') })
    .onClick(() => {
      if (item.applicantId === this.store.userId &&
        (item.status === 'draft' || item.status === 'rejected' || item.status === 'withdrawn')) {
        this.store.push('expenseForm', item.id);
        return;
      }
      this.store.openExpense(item.id);
    })
  }

  private filters(): string[] {
    const user = this.store.currentUser();
    const list: string[] = [];
    for (let i = 0; i < this.baseFilters.length; i++) {
      list.push(this.baseFilters[i]);
    }
    if (user !== null && hasRole(user, RoleCode.finance)) {
      list.push('待我审核');
    }
    if (user !== null && hasRole(user, RoleCode.cashier)) {
      list.push('待打款');
    }
    return list;
  }

  private rows(): Expense[] {
    const user = this.store.currentUser();
    if (user === null) {
      return [];
    }
    const list: Expense[] = [];
    for (let i = 0; i < this.store.expenses.length; i++) {
      const item = this.store.expenses[i];
      if (!this.visible(item) || !this.match(item)) {
        continue;
      }
      list.push(item);
    }
    list.sort((a: Expense, b: Expense) => {
      if (a.updatedAt === b.updatedAt) {
        return 0;
      }
      return a.updatedAt < b.updatedAt ? 1 : -1;
    });
    return list;
  }

  private visible(item: Expense): boolean {
    const user = this.store.currentUser();
    if (user === null) {
      return false;
    }
    if (this.filter === '待我审核' || this.filter === '待打款') {
      return TravelEngine.canSeeExpense(this.store, user, item);
    }
    if (item.applicantId === user.id) {
      return true;
    }
    return TravelEngine.canSeeExpense(this.store, user, item);
  }

  private match(item: Expense): boolean {
    if (this.filter === '全部') {
      return item.applicantId === this.store.userId || this.isQueue(item);
    }
    if (this.filter === '待我审核') {
      const task = this.store.currentTask('expense', item.id);
      return task !== null && task.assigneeId === this.store.userId && item.status === 'finance';
    }
    if (this.filter === '待打款') {
      return item.status === 'pay';
    }
    return expenseStatusLabel(item.status, item.rejectRole) === this.filter ||
      (this.filter === '审批中' && item.status === 'pending') ||
      (this.filter === '已驳回' && item.status === 'rejected');
  }

  private isQueue(item: Expense): boolean {
    const task = this.store.currentTask('expense', item.id);
    return task !== null && task.assigneeId === this.store.userId;
  }

  private tone(item: Expense): string {
    if (item.status === 'rejected') {
      return 'warn';
    }
    return statusTone(item.status);
  }

  private tripTitle(tripId: string): string {
    const trip: Trip | null = this.store.findTrip(tripId);
    if (trip === null) {
      return '未关联出差';
    }
    return trip.reason;
  }
}
