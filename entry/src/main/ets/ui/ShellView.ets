import { AppStore } from '../domain/Store';
import { HomeView } from './HomeView';
import { TripListView } from './TripListView';
import { TripFormView } from './TripFormView';
import { TripDetailView } from './TripDetailView';
import { ChangeView } from './ChangeView';
import { ExpenseListView } from './ExpenseListView';
import { ExpenseFormView } from './ExpenseFormView';
import { ExpenseDetailView } from './ExpenseDetailView';
import { MessageView } from './MessageView';
import { ApprovalView } from './ApprovalView';
import { ProfileView } from './ProfileView';
import { AccountView } from './AccountView';
import { ExtraPages } from './ExtraPages';

@Component
export struct ShellView {
  @ObjectLink store: AppStore;

  build() {
    Column() {
      Text(`${this.store.revision}${this.store.navRevision}`)
        .width(0)
        .height(0)
      if (this.store.banner.length > 0) {
        Text(this.store.banner)
          .width('100%')
          .fontSize(13)
          .fontColor($r('app.color.primary'))
          .backgroundColor($r('app.color.primary_soft'))
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .onClick(() => {
            this.store.clearBanner();
          })
      }
      if (this.store.frames.length === 0 && this.store.wide) {
        Row() {
          Column() {
            this.tabPage()
            this.tabBar()
          }
          .width(380)
          .height('100%')
          Column() {
            this.sidePane()
          }
          .layoutWeight(1)
          .height('100%')
          .backgroundColor($r('app.color.page_bg'))
        }
        .layoutWeight(1)
        .width('100%')
      } else if (this.store.frames.length === 0) {
        this.tabPage()
        this.tabBar()
      } else {
        this.stackPage()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
    .onAreaChange((_old: Area, neu: Area) => {
      this.updateWide(neu.width);
    })
  }

  @Builder
  tabPage() {
    if (this.store.tab === 0) {
      HomeView({ store: this.store })
    } else if (this.store.tab === 1) {
      TripListView({ store: this.store })
    } else if (this.store.tab === 2) {
      ExpenseListView({ store: this.store })
    } else {
      ProfileView({ store: this.store })
    }
  }

  @Builder
  tabBar() {
    Row() {
      this.tabItem('首页', 0)
      this.tabItem('出差', 1)
      this.tabItem('报销', 2)
      this.tabItem('我的', 3)
    }
    .width('100%')
    .height(56)
    .backgroundColor($r('app.color.card_bg'))
    .border({ width: { top: 0.5 }, color: $r('app.color.line') })
  }

  @Builder
  tabItem(title: string, index: number) {
    Text(title)
      .fontSize(14)
      .fontWeight(this.store.tab === index ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(this.store.tab === index ? $r('app.color.primary') : $r('app.color.text_secondary'))
      .layoutWeight(1)
      .textAlign(TextAlign.Center)
      .height(56)
      .onClick(() => {
        this.store.tab = index;
        this.store.touch();
      })
  }

  @Builder
  sidePane() {
    if (this.store.tab === 1 && this.store.selectedTripId.length > 0) {
      TripDetailView({ store: this.store, docId: this.store.selectedTripId, embedded: true })
    } else if (this.store.tab === 2 && this.store.selectedExpenseId.length > 0) {
      ExpenseDetailView({ store: this.store, docId: this.store.selectedExpenseId, embedded: true })
    } else {
      Column() {
        Text('在左侧选择一条单据')
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    }
  }

  @Builder
  stackPage() {
    if (this.pageName() === 'tripForm') {
      TripFormView({ store: this.store })
    } else if (this.pageName() === 'tripDetail') {
      TripDetailView({ store: this.store, docId: this.pageId(), embedded: false })
    } else if (this.pageName() === 'tripChange') {
      ChangeView({ store: this.store })
    } else if (this.pageName() === 'expenseForm') {
      ExpenseFormView({ store: this.store })
    } else if (this.pageName() === 'expenseDetail') {
      ExpenseDetailView({ store: this.store, docId: this.pageId(), embedded: false })
    } else if (this.pageName() === 'message') {
      MessageView({ store: this.store })
    } else if (this.pageName() === 'approval') {
      ApprovalView({ store: this.store })
    } else if (this.pageName() === 'account') {
      AccountView({ store: this.store })
    } else {
      ExtraPages({ store: this.store, page: this.pageName() })
    }
  }

  private pageName(): string {
    return this.store.top().name;
  }

  private pageId(): string {
    return this.store.top().docId;
  }

  private updateWide(value: Length): void {
    let width = 0;
    if (typeof value === 'number') {
      width = value;
    }
    const wide = width >= 840;
    if (wide === this.store.wide) {
      return;
    }
    this.store.wide = wide;
    this.store.touch();
  }
}
