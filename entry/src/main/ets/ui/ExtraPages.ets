import { preferences } from '@kit.ArkData';
import { allCities, expenseStatusLabel, hotelLimit, localLimit, mealLimit, permissionLines,
  tripStatusLabel } from '../data/Catalog';
import { RuleConfig } from '../data/Rules';
import { AbilityContext } from '../domain/AbilityContext';
import { TravelEngine } from '../domain/Engine';
import { money } from '../domain/Format';
import { AppStore } from '../domain/Store';
import { CityInfo, Expense, FeedbackNote, Trip } from '../model/Types';
import { PageHeader } from './Widgets';

@Component
export struct ExtraPages {
  @ObjectLink store: AppStore;
  @Prop page: string = '';
  @State keyword: string = '';
  @State feedback: string = '';
  @State hint: string = '';
  @State confirmReset: boolean = false;

  build() {
    Column() {
      PageHeader({
        title: this.title(),
        onBack: (): void => {
          this.store.back();
        }
      })
      if (this.page === 'policy') {
        this.policy()
      } else if (this.page === 'settings') {
        this.settings()
      } else if (this.page === 'help') {
        this.help()
      } else if (this.page === 'about') {
        this.about()
      } else if (this.page === 'rights') {
        this.rights()
      } else if (this.page === 'admin') {
        this.admin()
      } else {
        Text('页面不存在').margin(16).fontColor($r('app.color.text_secondary'))
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
  }

  @Builder
  policy() {
    Scroll() {
      Column() {
        Text(`${this.level()} 的住宿上限（元/晚）`)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .width('100%')
        Text(`一线 ${hotelLimit(this.level(), '一线')}  ·  新一线 ${hotelLimit(this.level(), '新一线')}  ·  其他 ${hotelLimit(this.level(), '其他')}`)
          .fontSize(14)
          .margin({ top: 6 })
          .width('100%')
        Text('餐补与市内交通按目的地城市档次，一天一份。一线 100 元，其他 80 元。')
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
          .margin({ top: 10 })
          .width('100%')
        Text(`部门负责人节点：金额达到 ${RuleConfig.amountDept} 元或天数达到 ${RuleConfig.dayDept} 天。`)
          .fontSize(13)
          .margin({ top: 8 })
          .width('100%')
        Text(`分管领导节点：金额达到 ${RuleConfig.amountExec} 元。报销超过申请 ${RuleConfig.deviation} 倍要说明。`)
          .fontSize(13)
          .margin({ top: 4 })
          .width('100%')
        Text(`结束后 ${RuleConfig.reimburseDays} 天内报销。驳回后 ${RuleConfig.rejectRetryDays} 天内可重提。`)
          .fontSize(13)
          .margin({ top: 4 })
          .width('100%')
        TextInput({ text: this.keyword, placeholder: '查城市，如杭州' }).margin({ top: 14 }).onChange((value: string) => {
          this.keyword = value;
        })
        ForEach(this.cities(), (city: CityInfo) => {
          Text(`${city.name}  ${city.province}  ${city.tier}  住宿${hotelLimit(this.level(), city.tier)}  餐补${mealLimit(city.tier)}  市内${localLimit(city.tier)}`)
            .fontSize(13)
            .width('100%')
            .padding({ top: 8, bottom: 8 })
            .border({ width: { bottom: 0.5 }, color: $r('app.color.line') })
        }, (city: CityInfo) => city.name)
      }
      .padding(16)
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .layoutWeight(1)
  }

  @Builder
  settings() {
    Column() {
      Row() {
        Text('消息角标').fontSize(16).layoutWeight(1).fontColor($r('app.color.text_primary'))
        Toggle({ type: ToggleType.Switch, isOn: this.store.notifyBadge }).onChange((on: boolean) => {
          this.store.notifyBadge = on;
          this.store.touch();
        })
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_bg'))
      Text('清除本地记住的账号').fontSize(16).width('100%').padding(16).backgroundColor($r('app.color.card_bg'))
        .margin({ top: 8 }).onClick(() => {
          this.clearAccount();
        })
      Text('重置演示数据').fontSize(16).fontColor($r('app.color.danger')).width('100%').padding(16)
        .backgroundColor($r('app.color.card_bg')).margin({ top: 8 }).onClick(() => {
          this.confirmReset = true;
        })
      if (this.hint.length > 0) {
        Text(this.hint).fontSize(13).margin({ top: 12 }).fontColor($r('app.color.text_secondary'))
      }
      if (this.confirmReset) {
        Text('重置后，当前进程里的申请、审批和报销会回到初始演示数据。').fontSize(13).margin({ top: 16 })
        Row() {
          Button('取消').layoutWeight(1).margin({ right: 8 }).onClick(() => {
            this.confirmReset = false;
          })
          Button('确认重置').layoutWeight(1).backgroundColor($r('app.color.danger')).onClick(() => {
            this.store.reloadSeed();
            this.confirmReset = false;
            this.hint = '演示数据已重置';
          })
        }
        .width('100%')
        .margin({ top: 8 })
      }
    }
    .width('100%')
    .padding(16)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  help() {
    Scroll() {
      Column() {
        Text('出差申请提交后，按金额、天数和是否超标决定审批链。').fontSize(14).width('100%')
        Text('报销只能核减，不能把金额改大。出纳不能给自己的单据打款。').fontSize(14).margin({ top: 8 }).width('100%')
        Text('发票号码 8 到 20 位，同一张票不能用在两张有效报销里。').fontSize(14).margin({ top: 8 }).width('100%')
        TextArea({ text: this.feedback, placeholder: '意见反馈，4 到 500 字' }).height(100).margin({ top: 16 })
          .onChange((value: string) => {
            this.feedback = value;
          })
        Button('提交反馈').width('100%').height(44).borderRadius(22).margin({ top: 12 }).backgroundColor($r('app.color.primary'))
          .onClick(() => {
            const result = TravelEngine.feedback(this.store, this.store.userId, this.feedback);
            this.hint = result.message;
            if (result.ok) {
              this.feedback = '';
            }
          })
        if (this.hint.length > 0) {
          Text(this.hint).fontSize(13).margin({ top: 8 }).fontColor($r('app.color.text_primary'))
        }
      }
      .padding(16)
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .layoutWeight(1)
  }

  @Builder
  about() {
    Column() {
      Text('鸿蒙差旅').fontSize(22).fontWeight(FontWeight.Bold).width('100%')
      Text('版本 1.0.0').fontSize(14).fontColor($r('app.color.text_secondary')).margin({ top: 6 }).width('100%')
      Text(`${RuleConfig.company} 内部演示。单据只保存在本应用进程里，退出应用后回到初始数据。`)
        .fontSize(14)
        .margin({ top: 12 })
        .width('100%')
      Text('本演示不订票、不识别发票、不连接银行。收款账户只保存卡号后四位。')
        .fontSize(14)
        .margin({ top: 8 })
        .width('100%')
    }
    .padding(16)
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }

  @Builder
  rights() {
    Column() {
      ForEach(this.lines(), (line: string) => {
        Text(line)
          .fontSize(14)
          .width('100%')
          .padding({ top: 10, bottom: 10 })
          .border({ width: { bottom: 0.5 }, color: $r('app.color.line') })
      }, (line: string) => line)
    }
    .padding({ left: 16, right: 16 })
    .width('100%')
  }

  @Builder
  admin() {
    Scroll() {
      Column() {
        Text('全部出差').fontSize(16).fontWeight(FontWeight.Medium).width('100%')
        ForEach(this.visibleTrips(), (trip: Trip) => {
          Text(`${trip.no}  ${this.store.userName(trip.applicantId)}  ${tripStatusLabel(trip.status)}  ${trip.reason}`)
            .fontSize(13)
            .width('100%')
            .padding({ top: 8, bottom: 8 })
            .onClick(() => {
              this.store.openTrip(trip.id);
            })
        }, (trip: Trip) => trip.id)
        Text('全部报销').fontSize(16).fontWeight(FontWeight.Medium).margin({ top: 12 }).width('100%')
        ForEach(this.visibleExpenses(), (item: Expense) => {
          Text(`${item.no}  ${this.store.userName(item.applicantId)}  ${expenseStatusLabel(item.status, item.rejectRole)}  ¥${money(item.declareTotal)}`)
            .fontSize(13)
            .width('100%')
            .padding({ top: 8, bottom: 8 })
            .onClick(() => {
              this.store.openExpense(item.id);
            })
        }, (item: Expense) => item.id)
        Text('意见反馈').fontSize(16).fontWeight(FontWeight.Medium).margin({ top: 12 }).width('100%')
        ForEach(this.store.feedbacks, (note: FeedbackNote) => {
          Text(`${note.time}  ${this.store.userName(note.userId)}  ${note.content}`)
            .fontSize(13)
            .width('100%')
            .padding({ top: 8, bottom: 8 })
        }, (note: FeedbackNote) => note.id)
      }
      .padding(16)
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .layoutWeight(1)
  }

  private title(): string {
    if (this.page === 'policy') {
      return '差旅标准';
    }
    if (this.page === 'settings') {
      return '设置';
    }
    if (this.page === 'help') {
      return '帮助与反馈';
    }
    if (this.page === 'about') {
      return '关于';
    }
    if (this.page === 'rights') {
      return '我的权限';
    }
    if (this.page === 'admin') {
      return '全部单据';
    }
    return '页面';
  }

  private level(): string {
    const user = this.store.currentUser();
    if (user === null) {
      return '员工';
    }
    return user.level;
  }

  private cities(): CityInfo[] {
    const key = this.keyword.trim();
    const list = allCities();
    if (key.length === 0) {
      return list;
    }
    const hit: CityInfo[] = [];
    for (let i = 0; i < list.length; i++) {
      if (list[i].name.indexOf(key) >= 0) {
        hit.push(list[i]);
      }
    }
    return hit;
  }

  private lines(): string[] {
    const user = this.store.currentUser();
    if (user === null) {
      return [];
    }
    return permissionLines(user);
  }

  private visibleTrips(): Trip[] {
    const user = this.store.currentUser();
    const list: Trip[] = [];
    if (user === null) {
      return list;
    }
    for (let i = 0; i < this.store.trips.length; i++) {
      const trip = this.store.trips[i];
      if (TravelEngine.canSeeTrip(this.store, user, trip)) {
        list.push(trip);
      }
    }
    return list;
  }

  private clearAccount(): void {
    const context = AbilityContext.context;
    if (context === null) {
      this.hint = '当前不能写入本地偏好';
      return;
    }
    try {
      const options: preferences.Options = { name: 'hm_travel' };
      const pref = preferences.getPreferencesSync(context, options);
      pref.deleteSync('account');
      pref.flush();
      this.hint = '已清除记住的账号';
    } catch (error) {
      this.hint = `清除失败 ${error}`;
    }
  }

  private visibleExpenses(): Expense[] {
    const user = this.store.currentUser();
    const list: Expense[] = [];
    if (user === null) {
      return list;
    }
    for (let i = 0; i < this.store.expenses.length; i++) {
      const item = this.store.expenses[i];
      if (TravelEngine.canSeeExpense(this.store, user, item)) {
        list.push(item);
      }
    }
    return list;
  }
}
