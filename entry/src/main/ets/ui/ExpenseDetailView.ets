import { Expense, ExpenseLine } from '../model/Types';
import { expenseStatusLabel, hasRole, statusTone } from '../data/Catalog';
import { RoleCode } from '../data/Rules';
import { cloneLines } from '../domain/Clone';
import { money, todayString } from '../domain/Format';
import { TravelEngine } from '../domain/Engine';
import { AppStore } from '../domain/Store';
import { PageHeader, StatusTag } from './Widgets';

@Component
export struct ExpenseDetailView {
  @ObjectLink store: AppStore;
  @Prop @Watch('reload') docId: string = '';
  @Prop embedded: boolean = false;
  @State lines: ExpenseLine[] = [];
  @State checked: boolean = false;
  @State panel: string = '';
  @State reason: string = '';
  @State payDate: string = todayString();
  @State serial: string = '';

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    const expense = this.store.findExpense(this.docId);
    if (expense === null) {
      this.lines = [];
      return;
    }
    this.lines = cloneLines(expense.lines);
    this.checked = expense.invoiceChecked;
    this.panel = '';
  }

  build() {
    Column() {
      Text(`${this.store.revision}`).width(0).height(0)
      PageHeader({
        title: '报销详情',
        showBack: !this.embedded,
        onBack: (): void => {
          this.store.back();
        }
      })
      if (this.current() === null) {
        Text('你没有这条单据的访问权限').margin(16).fontColor($r('app.color.text_secondary'))
      } else {
        Scroll() {
          Column() {
            this.head()
            this.lineBlock()
            this.actions()
          }
          .padding({ left: 16, right: 16, bottom: 24 })
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
      }
      if (this.panel.length > 0) {
        this.panelBox()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
  }

  @Builder
  head() {
    Column() {
      StatusTag({ text: this.label(), tone: statusTone(this.status()) })
      Text(this.meta()).fontSize(13).fontColor($r('app.color.text_secondary')).margin({ top: 8 }).width('100%')
      Text(`申报 ¥${money(this.declareAmount())}   核准 ¥${money(this.approvedAmount())}`)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 8 })
      Text(this.bankText()).fontSize(13).margin({ top: 6 }).width('100%')
      if (this.payText().length > 0) {
        Text(this.payText()).fontSize(13).fontColor($r('app.color.ok')).margin({ top: 6 }).width('100%')
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12)
  }

  @Builder
  lineBlock() {
    Text('费用').fontSize(15).fontWeight(FontWeight.Medium).margin({ top: 16, bottom: 8 })
    ForEach(this.lines, (line: ExpenseLine, index: number) => {
      Column() {
        Text(`${line.kind}  ${line.date}  ${line.city}  ${line.seat}`)
          .fontSize(14)
          .width('100%')
        Text(`申报 ¥${money(line.amount)}  核准 ¥${money(line.approved)}${line.over ? '  超标' : ''}`)
          .fontSize(12)
          .fontColor(line.over ? $r('app.color.warn') : $r('app.color.text_secondary'))
          .margin({ top: 4 })
        Text(`发票 ${line.invoiceNo}  ${line.buyer}  ${line.fileName}`)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .margin({ top: 4 })
        if (line.overReason.length > 0) {
          Text(line.overReason).fontSize(12).fontColor($r('app.color.warn')).margin({ top: 4 })
        }
        if (this.canCut()) {
          TextInput({ text: `${line.approved}`, placeholder: '核准金额' })
            .type(InputType.Number)
            .height(36).borderRadius(18)
            .margin({ top: 6 })
            .onChange((value: string) => {
              this.setApproved(index, value);
            })
          TextInput({ text: line.cutReason, placeholder: '核减原因，调低时至少 5 字' })
            .height(36).borderRadius(18)
            .margin({ top: 6 })
            .onChange((value: string) => {
              this.setCut(index, value);
            })
        } else if (line.cutReason.length > 0) {
          Text(`核减：${line.cutReason}`).fontSize(12).margin({ top: 4 })
        }
      }
      .width('100%')
      .padding(10)
      .margin({ bottom: 8 })
      .backgroundColor($r('app.color.card_bg'))
      .borderRadius(12)
    }, (line: ExpenseLine) => line.id)
    Text(`餐补 ¥${money(this.mealAmount())}`).fontSize(14).margin({ top: 4 })
  }

  @Builder
  actions() {
    Flex({ wrap: FlexWrap.Wrap }) {
      if (this.canEdit()) {
        Button('继续编辑').height(36).borderRadius(18).margin({ right: 8, bottom: 8 }).onClick(() => {
          this.store.push('expenseForm', this.docId);
        })
      }
      if (this.canWithdraw()) {
        Button('撤回').height(36).borderRadius(18).margin({ right: 8, bottom: 8 }).backgroundColor($r('app.color.danger_soft'))
          .fontColor($r('app.color.danger')).onClick(() => {
          const result = TravelEngine.withdraw(this.store, this.store.userId, 'expense', this.docId);
          this.store.tell(result.message);
        })
      }
      if (this.canUrge()) {
        Button('催办').height(36).borderRadius(18).margin({ right: 8, bottom: 8 }).onClick(() => {
          const result = TravelEngine.urge(this.store, this.store.userId, 'expense', this.docId);
          this.store.tell(result.message);
        })
      }
      if (this.canCut()) {
        Row() {
          Checkbox().select(this.checked).onChange((value: boolean) => {
            this.checked = value;
          })
          Text('我已核验票据').margin({ left: 8 })
        }
        .width('100%')
        .margin({ bottom: 8 })
        Button('审核通过').height(36).borderRadius(18).margin({ right: 8, bottom: 8 }).backgroundColor($r('app.color.primary'))
          .onClick(() => {
            this.pass();
          })
        Button('驳回').height(36).borderRadius(18).margin({ right: 8, bottom: 8 }).backgroundColor($r('app.color.danger_soft'))
          .fontColor($r('app.color.danger')).onClick(() => {
          this.panel = 'reject';
        })
      }
      if (this.canManagerAct()) {
        Button('同意').height(36).borderRadius(18).margin({ right: 8, bottom: 8 }).onClick(() => {
          this.manager(true);
        })
        Button('驳回').height(36).borderRadius(18).margin({ right: 8, bottom: 8 }).backgroundColor($r('app.color.danger_soft'))
          .fontColor($r('app.color.danger')).onClick(() => {
          this.panel = 'reject';
        })
      }
      if (this.canPay()) {
        Button('确认打款').height(36).borderRadius(18).backgroundColor($r('app.color.ok')).onClick(() => {
          this.panel = 'pay';
        })
      }
    }
    .width('100%')
    .margin({ top: 8 })
  }

  @Builder
  panelBox() {
    Column() {
      Column() {
        Text(this.panel === 'pay' ? '确认打款' : '驳回原因').fontSize(16).fontWeight(FontWeight.Medium)
        if (this.panel === 'pay') {
          TextInput({ text: this.payDate, placeholder: '付款日期 YYYY-MM-DD' }).margin({ top: 8 }).onChange((value: string) => {
            this.payDate = value;
          })
          TextInput({ text: this.serial, placeholder: '流水号 6-64 位' }).margin({ top: 8 }).onChange((value: string) => {
            this.serial = value;
          })
        } else {
          TextArea({ text: this.reason, placeholder: '至少 5 个字' }).height(80).margin({ top: 8 }).onChange((value: string) => {
            this.reason = value;
          })
        }
        Row() {
          Text('关闭').layoutWeight(1).textAlign(TextAlign.Center).onClick(() => {
            this.panel = '';
          })
          Text('确定').layoutWeight(1).textAlign(TextAlign.Center).fontColor($r('app.color.primary')).onClick(() => {
            this.confirm();
          })
        }
        .margin({ top: 12 })
        .width('100%')
      }
      .width('86%')
      .padding(16)
      .backgroundColor($r('app.color.card_bg'))
      .borderRadius(16)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#66000000')
  }

  private current(): Expense | null {
    const expense = this.store.findExpense(this.docId);
    const user = this.store.currentUser();
    if (expense === null || user === null || !TravelEngine.canSeeExpense(this.store, user, expense)) {
      return null;
    }
    return expense;
  }

  private status(): string {
    const expense = this.current();
    return expense === null ? '' : expense.status;
  }

  private label(): string {
    const expense = this.current();
    return expense === null ? '' : expenseStatusLabel(expense.status, expense.rejectRole);
  }

  private meta(): string {
    const expense = this.current();
    if (expense === null) {
      return '';
    }
    const trip = this.store.findTrip(expense.tripId);
    const title = trip === null ? '' : trip.reason;
    return `${expense.no}  ${title}`;
  }

  private declareAmount(): number {
    const expense = this.current();
    return expense === null ? 0 : expense.declareTotal;
  }

  private approvedAmount(): number {
    const expense = this.current();
    return expense === null ? 0 : expense.approvedTotal;
  }

  private mealAmount(): number {
    const expense = this.current();
    return expense === null ? 0 : expense.mealAmount;
  }

  private bankText(): string {
    const expense = this.current();
    if (expense === null || expense.bankTail.length === 0) {
      return '未选择收款账户';
    }
    return `${expense.accountName}  ${expense.bankName} 尾号${expense.bankTail}`;
  }

  private payText(): string {
    const expense = this.current();
    if (expense === null || expense.status !== 'paid') {
      return '';
    }
    return `已于 ${expense.payDate} 打款，流水号 ${expense.paySerial}`;
  }

  private mine(): boolean {
    const expense = this.current();
    return expense !== null && expense.applicantId === this.store.userId;
  }

  private canEdit(): boolean {
    const status = this.status();
    return this.mine() && (status === 'draft' || status === 'rejected' || status === 'withdrawn');
  }

  private canWithdraw(): boolean {
    const status = this.status();
    return this.mine() && (status === 'pending' || status === 'finance');
  }

  private canUrge(): boolean {
    return this.canWithdraw();
  }

  private canCut(): boolean {
    const task = this.store.currentTask('expense', this.docId);
    return task !== null && task.assigneeId === this.store.userId && task.nodeName === '财务审核';
  }

  private canManagerAct(): boolean {
    const task = this.store.currentTask('expense', this.docId);
    return task !== null && task.assigneeId === this.store.userId && task.nodeName !== '财务审核';
  }

  private canPay(): boolean {
    const user = this.store.currentUser();
    const expense = this.current();
    if (user === null || expense === null) {
      return false;
    }
    return hasRole(user, RoleCode.cashier) && expense.status === 'pay' && expense.applicantId !== user.id;
  }

  private setApproved(index: number, value: string): void {
    const next = cloneLines(this.lines);
    const amount = Number(value);
    if (index >= 0 && index < next.length) {
      next[index].approved = Number.isNaN(amount) ? 0 : amount;
      this.lines = next;
    }
  }

  private setCut(index: number, value: string): void {
    const next = cloneLines(this.lines);
    if (index >= 0 && index < next.length) {
      next[index].cutReason = value;
      this.lines = next;
    }
  }

  private pass(): void {
    const expense = this.current();
    if (expense === null) {
      return;
    }
    const result = TravelEngine.financePass(this.store, this.store.userId, expense.id, expense.version, this.lines,
      this.checked);
    this.store.tell(result.message);
    if (result.ok) {
      this.reload();
    }
  }

  private manager(agree: boolean): void {
    const expense = this.current();
    const task = this.store.currentTask('expense', this.docId);
    if (expense === null || task === null) {
      return;
    }
    const result = agree ?
      TravelEngine.approve(this.store, this.store.userId, task.id, expense.version, '') :
      TravelEngine.reject(this.store, this.store.userId, task.id, expense.version, this.reason);
    this.store.tell(result.message);
    this.panel = '';
  }

  private confirm(): void {
    if (this.panel === 'pay') {
      const expense = this.current();
      if (expense === null) {
        return;
      }
      const result = TravelEngine.pay(this.store, this.store.userId, expense.id, expense.version, this.payDate.trim(),
        this.serial);
      this.store.tell(result.message);
      this.panel = '';
      return;
    }
    if (this.canCut()) {
      const expense = this.current();
      const task = this.store.currentTask('expense', this.docId);
      if (expense === null || task === null) {
        return;
      }
      const result = TravelEngine.reject(this.store, this.store.userId, task.id, expense.version, this.reason);
      this.store.tell(result.message);
      this.panel = '';
      return;
    }
    this.manager(false);
  }
}
