import { ApprovalTask } from '../model/Types';
import { AppStore } from '../domain/Store';
import { PageHeader } from './Widgets';

@Component
export struct ApprovalView {
  @ObjectLink store: AppStore;
  @State tab: string = '待我审批';
  private tabs: string[] = ['待我审批', '我已处理', '我发起的'];

  build() {
    Column() {
      PageHeader({
        title: '审批中心',
        onBack: (): void => {
          this.store.back();
        }
      })
      Row() {
        ForEach(this.tabs, (item: string) => {
          Text(item)
            .fontSize(14)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .fontColor(this.tab === item ? $r('app.color.primary') : $r('app.color.text_secondary'))
            .onClick(() => {
              this.tab = item;
            })
        }, (item: string) => item)
      }
      .width('100%')
      .height(40)
      if (this.tab === '我发起的') {
        this.mine()
      } else {
        List({ space: 8 }) {
          ForEach(this.tasks(), (task: ApprovalTask) => {
            ListItem() {
              Column() {
                Text(`${this.kind(task)}  ${task.nodeName}`)
                  .fontSize(15)
                  .fontColor($r('app.color.text_primary'))
                  .width('100%')
                Text(`${this.store.userName(this.applicant(task))}  ${this.summary(task)}`)
                  .fontSize(12)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: 4 })
                if (this.over(task)) {
                  Text('含超标').fontSize(12).fontColor($r('app.color.warn')).margin({ top: 4 })
                }
              }
              .width('100%')
              .padding(12)
              .backgroundColor($r('app.color.card_bg'))
              .borderRadius(16)
              .border({ width: 1, color: $r('app.color.line') })
              .onClick(() => {
                this.open(task);
              })
            }
          }, (task: ApprovalTask) => `${task.id}${task.status}`)
        }
        .layoutWeight(1)
        .padding(16)
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  mine() {
    List() {
      ForEach(this.ownLines(), (line: string) => {
        ListItem() {
          Text(line)
            .fontSize(14)
            .width('100%')
            .padding(12)
            .backgroundColor($r('app.color.card_bg'))
            .borderRadius(10)
            .margin({ bottom: 8 })
        }
      }, (line: string) => line)
    }
    .layoutWeight(1)
    .padding(16)
  }

  private tasks(): ApprovalTask[] {
    const list: ApprovalTask[] = [];
    for (let i = 0; i < this.store.tasks.length; i++) {
      const task = this.store.tasks[i];
      if (task.assigneeId !== this.store.userId) {
        continue;
      }
      if (this.tab === '待我审批' && task.status === 'pending') {
        list.push(task);
      }
      if (this.tab === '我已处理' && (task.status === 'approved' || task.status === 'rejected')) {
        list.push(task);
      }
    }
    list.sort((a: ApprovalTask, b: ApprovalTask) => {
      const ao = this.over(a) ? 0 : 1;
      const bo = this.over(b) ? 0 : 1;
      if (ao !== bo) {
        return ao - bo;
      }
      return a.order - b.order;
    });
    return list;
  }

  private ownLines(): string[] {
    const lines: string[] = [];
    for (let i = 0; i < this.store.trips.length; i++) {
      const trip = this.store.trips[i];
      if (trip.applicantId === this.store.userId) {
        lines.push(`出差 ${trip.no} ${trip.reason}`);
      }
    }
    for (let i = 0; i < this.store.expenses.length; i++) {
      const expense = this.store.expenses[i];
      if (expense.applicantId === this.store.userId) {
        lines.push(`报销 ${expense.no} ¥${expense.declareTotal}`);
      }
    }
    return lines;
  }

  private kind(task: ApprovalTask): string {
    if (task.docType === 'expense') {
      return '报销';
    }
    if (task.docType === 'change') {
      return '变更';
    }
    if (task.docType === 'cancel') {
      return '取消';
    }
    return '出差';
  }

  private applicant(task: ApprovalTask): string {
    if (task.docType === 'expense') {
      const expense = this.store.findExpense(task.docId);
      return expense === null ? '' : expense.applicantId;
    }
    if (task.docType === 'change') {
      const change = this.store.findChange(task.docId);
      return change === null ? '' : change.applicantId;
    }
    const trip = this.store.findTrip(task.docId);
    return trip === null ? '' : trip.applicantId;
  }

  private summary(task: ApprovalTask): string {
    if (task.docType === 'expense') {
      const expense = this.store.findExpense(task.docId);
      return expense === null ? '' : expense.no;
    }
    if (task.docType === 'change') {
      const change = this.store.findChange(task.docId);
      return change === null ? '' : change.reason;
    }
    const trip = this.store.findTrip(task.docId);
    return trip === null ? '' : trip.reason;
  }

  private over(task: ApprovalTask): boolean {
    if (task.docType === 'trip' || task.docType === 'cancel') {
      const trip = this.store.findTrip(task.docId);
      return trip !== null && trip.overStandard;
    }
    if (task.docType === 'change') {
      const change = this.store.findChange(task.docId);
      return change !== null && change.overStandard;
    }
    const expense = this.store.findExpense(task.docId);
    if (expense === null) {
      return false;
    }
    for (let i = 0; i < expense.lines.length; i++) {
      if (expense.lines[i].over) {
        return true;
      }
    }
    return false;
  }

  private open(task: ApprovalTask): void {
    if (task.docType === 'expense') {
      this.store.openExpense(task.docId);
      return;
    }
    if (task.docType === 'change') {
      const change = this.store.findChange(task.docId);
      if (change !== null) {
        this.store.openTrip(change.tripId);
      }
      return;
    }
    this.store.openTrip(task.docId);
  }
}
