import { canOpenApproval, roleTitle } from '../data/Catalog';
import { TravelEngine } from '../domain/Engine';
import { money } from '../domain/Format';
import { AppStore } from '../domain/Store';
import { Trip } from '../model/Types';
import { FitFrame } from './Theme';

@Component
export struct ProfileView {
  @ObjectLink store: AppStore;

  build() {
    FitFrame() {
    Scroll() {
      Column() {
        Text(`${this.store.revision}`).width(0).height(0)
        Row() {
          Text(this.avatar())
            .width(56)
            .height(56)
            .fontSize(24)
            .fontColor($r('app.color.on_primary'))
            .textAlign(TextAlign.Center)
            .backgroundColor($r('app.color.primary'))
            .borderRadius(28)
          Column() {
            Text(this.name()).fontSize(20).fontWeight(FontWeight.Bold).fontColor($r('app.color.text_primary'))
            Text(this.sub()).fontSize(13).fontColor($r('app.color.text_secondary')).margin({ top: 4 })
          }
          .alignItems(HorizontalAlign.Start)
          .margin({ left: 12 })
        }
        .width('100%')
        .padding(16)
        Text(this.stats()).fontSize(13).fontColor($r('app.color.text_secondary')).margin({ left: 16, right: 16 })
        this.menu('我的出差', () => {
          this.store.tab = 1;
          this.store.touch();
        })
        this.menu('我的报销', () => {
          this.store.tab = 2;
          this.store.touch();
        })
        if (this.showApproval()) {
          this.menu('审批中心', () => {
            this.store.push('approval', '');
          })
        }
        this.menu('收款账户', () => {
          this.store.push('account', '');
        })
        this.menu('差旅标准', () => {
          this.store.push('policy', '');
        })
        this.menu('我的权限', () => {
          this.store.push('rights', '');
        })
        if (this.isAdmin()) {
          this.menu('全部单据', () => {
            this.store.push('admin', '');
          })
        }
        this.menu('设置', () => {
          this.store.push('settings', '');
        })
        this.menu('帮助与反馈', () => {
          this.store.push('help', '');
        })
        this.menu('关于', () => {
          this.store.push('about', '');
        })
        Button('退出登录')
          .width('92%')
          .alignSelf(ItemAlign.Center)
          .margin({ top: 20, bottom: 28 })
          .height(44)
          .fontSize(16)
          .borderRadius(22)
          .backgroundColor($r('app.color.danger_soft'))
          .fontColor($r('app.color.danger'))
          .onClick(() => {
            TravelEngine.logout(this.store);
          })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    }
  }

  @Builder
  menu(title: string, action: () => void) {
    Text(title)
      .fontSize(16)
      .fontColor($r('app.color.text_primary'))
      .width('100%')
      .constraintSize({ minHeight: 52 })
      .padding({ left: 16, right: 16, top: 14, bottom: 14 })
      .border({ width: { bottom: 0.5 }, color: $r('app.color.line') })
      .backgroundColor($r('app.color.card_bg'))
      .onClick(action)
  }

  private avatar(): string {
    const user = this.store.currentUser();
    if (user === null || user.name.length === 0) {
      return '旅';
    }
    return user.name.substring(0, 1);
  }

  private name(): string {
    const user = this.store.currentUser();
    return user === null ? '' : user.name;
  }

  private sub(): string {
    const user = this.store.currentUser();
    if (user === null) {
      return '';
    }
    let roles = '';
    for (let i = 0; i < user.roles.length; i++) {
      if (i > 0) {
        roles = roles + ' / ';
      }
      roles = roles + roleTitle(user.roles[i]);
    }
    return `${user.department} · ${user.job} · ${user.level} · ${roles}`;
  }

  private stats(): string {
    const user = this.store.currentUser();
    if (user === null) {
      return '';
    }
    let settled = 0;
    let pending = 0;
    let paid = 0;
    for (let i = 0; i < this.store.trips.length; i++) {
      const trip: Trip = this.store.trips[i];
      if (trip.applicantId !== user.id) {
        continue;
      }
      if (trip.status === 'settled') {
        settled++;
      }
      if (trip.status === 'pending' || trip.status === 'changing') {
        pending++;
      }
    }
    for (let i = 0; i < this.store.expenses.length; i++) {
      const expense = this.store.expenses[i];
      if (expense.applicantId === user.id && expense.status === 'paid') {
        paid += expense.approvedTotal;
      }
    }
    return `已结清 ${settled} 次 · 审批中 ${pending} 张 · 已报销 ¥${money(paid)}`;
  }

  private showApproval(): boolean {
    const user = this.store.currentUser();
    return user !== null && canOpenApproval(user);
  }

  private isAdmin(): boolean {
    const user = this.store.currentUser();
    if (user === null) {
      return false;
    }
    for (let i = 0; i < user.roles.length; i++) {
      if (user.roles[i] === 'admin') {
        return true;
      }
    }
    return false;
  }
}
