import { ActionLog, AppMessage, ApprovalTask, BankAccount, ChangeDoc, Expense, FeedbackNote, LoginGuard,
  NavFrame, Trip, User } from '../model/Types';
import { createSeed, SeedPack } from '../data/Seed';

@Observed
export class AppStore {
  static shared: AppStore = new AppStore();

  revision: number = 0;
  navRevision: number = 0;
  userId: string = '';
  tab: number = 0;
  windowWidth: number = 0;
  wide: boolean = false;
  banner: string = '';
  tripFilter: string = '全部';
  expenseFilter: string = '';
  selectedTripId: string = '';
  selectedExpenseId: string = '';
  frames: NavFrame[] = [];
  users: User[] = [];
  banks: BankAccount[] = [];
  trips: Trip[] = [];
  changes: ChangeDoc[] = [];
  expenses: Expense[] = [];
  tasks: ApprovalTask[] = [];
  logs: ActionLog[] = [];
  messages: AppMessage[] = [];
  feedbacks: FeedbackNote[] = [];
  guards: LoginGuard[] = [];
  seq: number = 1000;
  dailySeq: number = 20;
  notifyBadge: boolean = true;

  constructor() {
    this.applyPack(createSeed());
  }

  applyPack(pack: SeedPack): void {
    this.users = pack.users;
    this.banks = pack.banks;
    this.trips = pack.trips;
    this.changes = pack.changes;
    this.expenses = pack.expenses;
    this.tasks = pack.tasks;
    this.logs = pack.logs;
    this.messages = pack.messages;
    this.feedbacks = [];
    this.guards = [];
    this.seq = 1000;
    this.dailySeq = 20;
  }

  applyWindow(width: number): void {
    if (width <= 0) {
      return;
    }
    const wide = width >= 840;
    if (this.windowWidth === width && this.wide === wide) {
      return;
    }
    this.windowWidth = width;
    this.wide = wide;
    this.touch();
  }

  touch(): void {
    this.revision = this.revision + 1;
  }

  tell(message: string): void {
    this.banner = message;
    this.touch();
  }

  clearBanner(): void {
    this.banner = '';
    this.touch();
  }

  top(): NavFrame {
    if (this.frames.length === 0) {
      const root = new NavFrame();
      root.name = 'tabs';
      return root;
    }
    return this.frames[this.frames.length - 1];
  }

  push(name: string, docId: string): void {
    const frame = new NavFrame();
    frame.name = name;
    frame.docId = docId;
    const next: NavFrame[] = [];
    for (let i = 0; i < this.frames.length; i++) {
      next.push(this.frames[i]);
    }
    next.push(frame);
    this.frames = next;
    this.navRevision = this.navRevision + 1;
    this.touch();
  }

  back(): void {
    if (this.frames.length === 0) {
      return;
    }
    const next: NavFrame[] = [];
    for (let i = 0; i < this.frames.length - 1; i++) {
      next.push(this.frames[i]);
    }
    this.frames = next;
    this.navRevision = this.navRevision + 1;
    this.touch();
  }

  home(): void {
    this.frames = [];
    this.navRevision = this.navRevision + 1;
    this.touch();
  }

  openTrip(id: string): void {
    if (this.wide) {
      this.tab = 1;
      this.selectedTripId = id;
      this.frames = [];
      this.navRevision = this.navRevision + 1;
      this.touch();
      return;
    }
    this.push('tripDetail', id);
  }

  openExpense(id: string): void {
    if (this.wide) {
      this.tab = 2;
      this.selectedExpenseId = id;
      this.frames = [];
      this.navRevision = this.navRevision + 1;
      this.touch();
      return;
    }
    this.push('expenseDetail', id);
  }

  nextId(prefix: string): string {
    this.seq = this.seq + 1;
    return `${prefix}_${this.seq}`;
  }

  findUser(id: string): User | null {
    for (let i = 0; i < this.users.length; i++) {
      if (this.users[i].id === id) {
        return this.users[i];
      }
    }
    return null;
  }

  findUserByAccount(account: string): User | null {
    const key = account.trim();
    for (let i = 0; i < this.users.length; i++) {
      const user = this.users[i];
      if (user.staffNo === key || user.phone === key) {
        return user;
      }
    }
    return null;
  }

  currentUser(): User | null {
    return this.findUser(this.userId);
  }

  findTrip(id: string): Trip | null {
    for (let i = 0; i < this.trips.length; i++) {
      if (this.trips[i].id === id) {
        return this.trips[i];
      }
    }
    return null;
  }

  findChange(id: string): ChangeDoc | null {
    for (let i = 0; i < this.changes.length; i++) {
      if (this.changes[i].id === id) {
        return this.changes[i];
      }
    }
    return null;
  }

  findExpense(id: string): Expense | null {
    for (let i = 0; i < this.expenses.length; i++) {
      if (this.expenses[i].id === id) {
        return this.expenses[i];
      }
    }
    return null;
  }

  findTask(id: string): ApprovalTask | null {
    for (let i = 0; i < this.tasks.length; i++) {
      if (this.tasks[i].id === id) {
        return this.tasks[i];
      }
    }
    return null;
  }

  currentTask(docType: string, docId: string): ApprovalTask | null {
    for (let i = 0; i < this.tasks.length; i++) {
      const task = this.tasks[i];
      if (task.docType === docType && task.docId === docId && task.status === 'pending') {
        return task;
      }
    }
    return null;
  }

  userName(id: string): string {
    const user = this.findUser(id);
    if (user === null) {
      return '未知';
    }
    return user.name;
  }

  reloadSeed(): void {
    const keepUser = this.userId;
    const badge = this.notifyBadge;
    this.applyPack(createSeed());
    this.userId = '';
    const still = this.findUser(keepUser);
    if (still !== null && still.active) {
      this.userId = keepUser;
    }
    this.tab = 0;
    this.frames = [];
    this.banner = '演示数据已重置';
    this.notifyBadge = badge;
    this.selectedTripId = '';
    this.selectedExpenseId = '';
    this.touch();
  }
}
