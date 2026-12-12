import { AppStore } from '../domain/Store';
import { formMax, masterWidth, railWidth } from './Theme';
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
      Text(`${this.store.revision}${this.store.navRevision}${this.store.windowWidth}`)
        .width(0)
        .height(0)
      if (this.store.banner.length > 0) {
        Text(this.store.banner)
          .width('100%')
          .fontSize(14)
          .fontColor($r('app.color.primary'))
          .backgroundColor($r('app.color.primary_soft'))
          .padding({ left: 16, right: 16, top: 10, bottom: 10 })
          .onClick(() => {
            this.store.clearBanner();
          })
      }
      if (this.store.frames.length > 0) {
        this.stackFrame()
      } else if (railWidth(this.store.windowWidth) > 0) {
        Row() {
          this.sideNav()
          this.mainPane()
        }
        .layoutWeight(1)
        .width('100%')
      } else {
        this.mainPane()
        this.tabBar()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
    .onAreaChange((_old: Area, neu: Area) => {
      if (typeof neu.width === 'number') {
        this.store.applyWindow(neu.width);
      }
    })
  }

  @Builder
  mainPane() {
    if (this.store.wide && (this.store.tab === 1 || this.store.tab === 2)) {
      Row() {
        Column() {
          this.tabPage()
        }
        .width(masterWidth(this.store.windowWidth))
        .height('100%')
        .constraintSize({ minWidth: 300, maxWidth: 420 })
        Column() {
          this.sidePane()
        }
        .layoutWeight(1)
        .height('100%')
        .border({ width: { left: 0.5 }, color: $r('app.color.line') })
        .backgroundColor($r('app.color.page_bg'))
      }
      .width('100%')
      .height('100%')
    } else {
      Column() {
        this.tabPage()
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  stackFrame() {
    Row() {
      Column() {
        this.stackPage()
      }
      .width('100%')
      .height('100%')
      .constraintSize({ maxWidth: formMax(this.store.windowWidth) })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('app.color.page_bg'))
  }

  @Builder
  sideNav() {
    Column() {
      Text('鸿蒙差旅')
        .fontSize(railWidth(this.store.windowWidth) >= 160 ? 18 : 12)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.primary'))
        .margin({ top: 20, bottom: 16 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      this.navItem('首页', 0)
      this.navItem('出差', 1)
      this.navItem('报销', 2)
      this.navItem('我的', 3)
      Blank()
    }
    .width(railWidth(this.store.windowWidth))
    .height('100%')
    .backgroundColor($r('app.color.card_bg'))
    .border({ width: { right: 0.5 }, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  navItem(title: string, index: number) {
    Text(title)
      .fontSize(railWidth(this.store.windowWidth) >= 160 ? 16 : 13)
      .fontWeight(this.store.tab === index ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(this.store.tab === index ? $r('app.color.primary') : $r('app.color.text_secondary'))
      .width(railWidth(this.store.windowWidth) >= 160 ? 164 : 72)
      .height(44)
      .textAlign(TextAlign.Center)
      .borderRadius(12)
      .backgroundColor(this.store.tab === index ? $r('app.color.primary_soft') : Color.Transparent)
      .margin({ bottom: 4 })
      .onClick(() => {
        this.store.tab = index;
        this.store.touch();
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
    Column() {
      Text(title)
        .fontSize(12)
        .fontWeight(this.store.tab === index ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.store.tab === index ? $r('app.color.primary') : $r('app.color.text_secondary'))
      Row()
        .width(16)
        .height(3)
        .margin({ top: 4 })
        .borderRadius(2)
        .backgroundColor(this.store.tab === index ? $r('app.color.primary') : Color.Transparent)
    }
    .layoutWeight(1)
    .height(56)
    .justifyContent(FlexAlign.Center)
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
        Text(this.store.tab === 1 ? '选择一条出差申请' : '选择一张报销单')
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
}
