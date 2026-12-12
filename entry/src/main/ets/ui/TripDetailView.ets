import { ApprovalTask, Segment, Trip, User } from '../model/Types';
import { statusTone, tripStatusLabel } from '../data/Catalog';
import { money } from '../domain/Format';
import { TravelEngine } from '../domain/Engine';
import { AppStore } from '../domain/Store';
import { PageHeader, StatusTag } from './Widgets';

@Component
export struct TripDetailView {
  @ObjectLink store: AppStore;
  @Prop @Watch('reload') docId: string = '';
  @Prop embedded: boolean = false;
  @State panel: string = '';
  @State reason: string = '';
  @State targetId: string = '';

  reload(): void {
    this.panel = '';
    this.reason = '';
  }

  build() {
    Column() {
      Text(`${this.store.revision}`)
        .width(0)
        .height(0)
      PageHeader({
        title: '出差详情',
        showBack: !this.embedded,
        onBack: (): void => {
          this.store.back();
        }
      })
      if (this.current() === null) {
        Text('你没有这条单据的访问权限')
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .margin(16)
      } else {
        Scroll() {
          Column() {
            this.summary()
            this.segmentBlock()
            this.chain()
            this.logBlock()
            this.actions()
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 24 })
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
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
  summary() {
    Column() {
      Row() {
        StatusTag({ text: tripStatusLabel(this.status()), tone: statusTone(this.status()) })
        if (this.flagOver()) {
          Text('超标').fontSize(12).fontColor($r('app.color.warn')).margin({ left: 8 })
        }
        if (this.flagSupplement()) {
          Text('补单').fontSize(12).fontColor($r('app.color.warn')).margin({ left: 8 })
        }
        if (this.flagCancel()) {
          Text('取消审批中').fontSize(12).fontColor($r('app.color.primary')).margin({ left: 8 })
        }
      }
      Text(this.fieldReason())
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: 8 })
      Text(this.fieldMeta())
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: 4 })
      Text(this.fieldWhen())
        .fontSize(14)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: 8 })
      Text(this.fieldMeal())
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: 4 })
      if (this.fieldOverReason().length > 0) {
        Text(`超标原因：${this.fieldOverReason()}`)
          .fontSize(13)
          .fontColor($r('app.color.warn'))
          .margin({ top: 8 })
      }
      ForEach(this.overItems(), (item: string, index: number) => {
        Text(item).fontSize(12).fontColor($r('app.color.warn')).margin({ top: 4 })
      }, (item: string, index: number) => `${index}${item}`)
    }
    .width('100%')
    .padding(12)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12)
  }

  @Builder
  segmentBlock() {
    Text('行程').fontSize(15).fontWeight(FontWeight.Medium).margin({ top: 16, bottom: 8 })
    ForEach(this.segmentList(), (seg: Segment, index: number) => {
      Text(`${index + 1}. ${seg.fromCity} → ${seg.toCity}  ${seg.date}  ${seg.mode} ${seg.seat}  住${seg.stayNights}晚`)
        .fontSize(13)
        .fontColor($r('app.color.text_primary'))
        .margin({ bottom: 6 })
        .width('100%')
    }, (seg: Segment, index: number) => `${index}${seg.toCity}${seg.date}`)
  }

  @Builder
  chain() {
    Text('审批进度').fontSize(15).fontWeight(FontWeight.Medium).margin({ top: 8, bottom: 8 })
    ForEach(this.tasks(), (task: ApprovalTask) => {
      Column() {
        Text(`${task.nodeName}  ${this.store.userName(task.assigneeId)}  ${this.taskText(task)}`)
          .fontSize(13)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
        if (task.comment.length > 0) {
          Text(task.comment).fontSize(12).fontColor($r('app.color.text_secondary')).margin({ top: 2 })
        }
      }
      .margin({ bottom: 8 })
      .width('100%')
    }, (task: ApprovalTask) => task.id)
  }

  @Builder
  logBlock() {
    if (this.logLines().length > 0) {
      Text('记录').fontSize(15).fontWeight(FontWeight.Medium).margin({ top: 8, bottom: 8 })
      ForEach(this.logLines(), (line: string, index: number) => {
        Text(line).fontSize(12).fontColor($r('app.color.text_secondary')).margin({ bottom: 4 }).width('100%')
      }, (line: string, index: number) => `${index}${line}`)
    }
  }

  @Builder
  actions() {
    Flex({ wrap: FlexWrap.Wrap }) {
      if (this.canEdit()) {
        this.actionButton('编辑', false, () => {
          this.store.push('tripForm', this.docId);
        })
      }
      if (this.canSubmit()) {
        this.actionButton('提交', false, () => {
          const trip = this.current();
          if (trip === null) {
            return;
          }
          const result = TravelEngine.submitTrip(this.store, this.store.userId, trip.id, trip.version);
          this.store.tell(result.message);
        })
      }
      if (this.canDelete()) {
        this.actionButton('删除', true, () => {
          const result = TravelEngine.deleteTrip(this.store, this.store.userId, this.docId);
          this.store.tell(result.message);
          if (result.ok && !this.embedded) {
            this.store.back();
          }
        })
      }
      if (this.canUrge()) {
        this.actionButton('催办', false, () => {
          const result = TravelEngine.urge(this.store, this.store.userId, this.taskDoc(), this.taskDocId());
          this.store.tell(result.message);
        })
      }
      if (this.canWithdraw()) {
        this.actionButton('撤回', true, () => {
          const result = TravelEngine.withdraw(this.store, this.store.userId, this.taskDoc(), this.taskDocId());
          this.store.tell(result.message);
        })
      }
      if (this.canChange()) {
        this.actionButton('变更', false, () => {
          this.store.push('tripChange', this.docId);
        })
      }
      if (this.canCancel()) {
        this.actionButton(this.status() === 'traveling' ? '申请取消' : '取消', true, () => {
          if (this.status() === 'wait_go') {
            const result = TravelEngine.requestCancel(this.store, this.store.userId, this.docId, '待出行取消');
            this.store.tell(result.message);
            return;
          }
          this.panel = 'cancel';
        })
      }
      if (this.canExpense()) {
        this.actionButton('去报销', false, () => {
          const result = TravelEngine.createExpense(this.store, this.store.userId, this.docId);
          if (!result.ok) {
            this.store.tell(result.message);
            return;
          }
          this.store.push('expenseForm', result.dataId);
        })
      }
      if (this.myTask() !== null) {
        this.actionButton('同意', false, () => {
          this.decide(true);
        })
        this.actionButton('驳回', true, () => {
          this.panel = 'reject';
        })
        this.actionButton('转交', false, () => {
          this.panel = 'transfer';
        })
      }
    }
    .width('100%')
    .margin({ top: 12 })
  }

  @Builder
  actionButton(title: string, danger: boolean, action: () => void) {
    Button(title)
      .height(36)
      .borderRadius(18)
      .fontSize(13)
      .margin({ right: 8, bottom: 8 })
      .backgroundColor(danger ? $r('app.color.danger_soft') : $r('app.color.primary'))
      .fontColor(danger ? $r('app.color.danger') : $r('app.color.on_primary'))
      .onClick(action)
  }

  @Builder
  panelBox() {
    Column() {
      Column() {
        Text(this.panel === 'reject' ? '驳回原因' : this.panel === 'cancel' ? '取消原因' : '转交给')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
        if (this.panel === 'transfer') {
          List() {
            ForEach(this.candidates(), (user: User) => {
              ListItem() {
                Text(`${user.name} · ${user.department}`)
                  .width('100%')
                  .padding(8)
                  .backgroundColor(this.targetId === user.id ? $r('app.color.primary_soft') : $r('app.color.page_bg'))
                  .onClick(() => {
                    this.targetId = user.id;
                  })
              }
            }, (user: User) => user.id)
          }
          .height(160)
          .width('100%')
        }
        TextArea({ text: this.reason, placeholder: '至少 5 个字' })
          .width('100%')
          .height(72)
          .margin({ top: 8 })
          .onChange((value: string) => {
            this.reason = value;
          })
        Row() {
          Text('关闭')
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .fontColor($r('app.color.text_secondary'))
            .onClick(() => {
              this.panel = '';
            })
          Text('确定')
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .fontColor($r('app.color.primary'))
            .onClick(() => {
              this.confirmPanel();
            })
        }
        .width('100%')
        .margin({ top: 12 })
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

  private current(): Trip | null {
    const trip = this.store.findTrip(this.docId);
    const user = this.store.currentUser();
    if (trip === null || user === null || !TravelEngine.canSeeTrip(this.store, user, trip)) {
      return null;
    }
    return trip;
  }

  private status(): string {
    const trip = this.current();
    return trip === null ? '' : trip.status;
  }

  private fieldReason(): string {
    const trip = this.current();
    return trip === null ? '' : trip.reason;
  }

  private fieldMeta(): string {
    const trip = this.current();
    return trip === null ? '' : `${trip.no}  · 版本 ${trip.version}`;
  }

  private fieldWhen(): string {
    const trip = this.current();
    return trip === null ? '' : `${trip.startDate} 至 ${trip.endDate}  · 预计 ¥${money(trip.total)}`;
  }

  private fieldMeal(): string {
    const trip = this.current();
    return trip === null ? '' : `餐补预估 ¥${money(trip.mealEstimate)}`;
  }

  private fieldOverReason(): string {
    const trip = this.current();
    return trip === null ? '' : trip.overReason;
  }

  private overItems(): string[] {
    const trip = this.current();
    return trip === null ? [] : trip.overItems;
  }

  private segmentList(): Segment[] {
    const trip = this.current();
    return trip === null ? [] : trip.segments;
  }

  private flagOver(): boolean {
    const trip = this.current();
    return trip !== null && trip.overStandard;
  }

  private flagSupplement(): boolean {
    const trip = this.current();
    return trip !== null && trip.supplement;
  }

  private flagCancel(): boolean {
    const trip = this.current();
    return trip !== null && trip.cancelPending;
  }

  private tasks(): ApprovalTask[] {
    const list: ApprovalTask[] = [];
    const changeId = this.changeId();
    for (let i = 0; i < this.store.tasks.length; i++) {
      const task = this.store.tasks[i];
      if ((task.docType === 'trip' || task.docType === 'cancel') && task.docId === this.docId) {
        list.push(task);
      }
      if (changeId.length > 0 && task.docType === 'change' && task.docId === changeId) {
        list.push(task);
      }
    }
    return list;
  }

  private changeId(): string {
    for (let i = 0; i < this.store.changes.length; i++) {
      const change = this.store.changes[i];
      if (change.tripId === this.docId && change.status === 'pending') {
        return change.id;
      }
    }
    return '';
  }

  private myTask(): ApprovalTask | null {
    const list = this.tasks();
    for (let i = 0; i < list.length; i++) {
      if (list[i].status === 'pending' && list[i].assigneeId === this.store.userId) {
        return list[i];
      }
    }
    return null;
  }

  private mine(): boolean {
    const trip = this.current();
    return trip !== null && trip.applicantId === this.store.userId;
  }

  private canEdit(): boolean {
    const status = this.status();
    return this.mine() && (status === 'draft' || status === 'rejected' || status === 'withdrawn');
  }

  private canSubmit(): boolean {
    return this.canEdit();
  }

  private canDelete(): boolean {
    const status = this.status();
    return this.mine() && (status === 'draft' || status === 'withdrawn');
  }

  private canUrge(): boolean {
    return this.mine() && (this.status() === 'pending' || this.status() === 'changing' || this.flagCancel());
  }

  private canWithdraw(): boolean {
    return this.canUrge();
  }

  private canChange(): boolean {
    return this.mine() && (this.status() === 'wait_go' || this.status() === 'traveling');
  }

  private canCancel(): boolean {
    return this.canChange() && !this.flagCancel();
  }

  private canExpense(): boolean {
    if (!this.mine()) {
      return false;
    }
    if (this.status() === 'ended') {
      return true;
    }
    const trip = this.current();
    return trip !== null && trip.status === 'cancelled' && trip.started;
  }

  private taskDoc(): string {
    if (this.status() === 'changing') {
      return 'change';
    }
    if (this.flagCancel()) {
      return 'cancel';
    }
    return 'trip';
  }

  private taskDocId(): string {
    if (this.taskDoc() === 'change') {
      return this.changeId();
    }
    return this.docId;
  }

  private taskText(task: ApprovalTask): string {
    if (task.status === 'pending') {
      return task.transferFrom.length > 0 ? `待处理，由${task.transferFrom}转交` : '待处理';
    }
    if (task.status === 'approved') {
      return '已同意';
    }
    if (task.status === 'rejected') {
      return '已驳回';
    }
    if (task.status === 'waiting') {
      return '等待中';
    }
    return '已关闭';
  }

  private logLines(): string[] {
    const lines: string[] = [];
    const changeId = this.changeId();
    for (let i = 0; i < this.store.logs.length; i++) {
      const item = this.store.logs[i];
      if (item.docId === this.docId || (changeId.length > 0 && item.docId === changeId)) {
        lines.push(`${item.time} ${this.store.userName(item.userId)} ${item.action} ${item.comment}`);
      }
    }
    return lines;
  }

  private candidates(): User[] {
    const list: User[] = [];
    const trip = this.current();
    for (let i = 0; i < this.store.users.length; i++) {
      const user = this.store.users[i];
      if (!user.active || user.id === this.store.userId) {
        continue;
      }
      if (trip !== null && user.id === trip.applicantId) {
        continue;
      }
      list.push(user);
    }
    return list;
  }

  private versionOf(task: ApprovalTask): number {
    if (task.docType === 'change') {
      const change = this.store.findChange(task.docId);
      return change === null ? 1 : change.version;
    }
    const trip = this.current();
    return trip === null ? 1 : trip.version;
  }

  private decide(agree: boolean): void {
    const task = this.myTask();
    if (task === null) {
      return;
    }
    const result = agree ?
      TravelEngine.approve(this.store, this.store.userId, task.id, this.versionOf(task), '') :
      TravelEngine.reject(this.store, this.store.userId, task.id, this.versionOf(task), this.reason);
    this.store.tell(result.message);
    this.panel = '';
    this.reason = '';
  }

  private confirmPanel(): void {
    if (this.panel === 'reject') {
      this.decide(false);
      return;
    }
    if (this.panel === 'cancel') {
      const result = TravelEngine.requestCancel(this.store, this.store.userId, this.docId, this.reason);
      this.store.tell(result.message);
      this.panel = '';
      return;
    }
    const task = this.myTask();
    if (task === null) {
      return;
    }
    const result = TravelEngine.transfer(this.store, this.store.userId, task.id, this.targetId, this.reason);
    this.store.tell(result.message);
    this.panel = '';
  }
}
