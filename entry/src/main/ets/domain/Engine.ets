import { ActionLog, AppMessage, ApprovalTask, BankAccount, ChainNode, ChangeDoc, CheckResult, Expense,
  ExpenseLine, FeedbackNote, LoginGuard, MealDay, Segment, Trip, User } from '../model/Types';
import { findCity, hasRole, hotelLimit, invoiceTitles, localLimit, mealLimit, needsSeat, seatOptions,
  seatTooHigh } from '../data/Catalog';
import { RoleCode, RuleConfig } from '../data/Rules';
import { cloneLines, cloneSegments } from './Clone';
import { addDays, cents, compactText, dateRange, diffDays, earliestSupplementDate, isDateText, money, nowText,
  pad4, todayString } from './Format';
import { AppStore } from './Store';

export class TodoCount {
  approve: number = 0;
  rejected: number = 0;
  reimburse: number = 0;
  finance: number = 0;
  pay: number = 0;
}

function fail(message: string): CheckResult {
  const result = new CheckResult();
  result.ok = false;
  result.message = message;
  return result;
}

function done(message: string): CheckResult {
  const result = new CheckResult();
  result.ok = true;
  result.message = message;
  return result;
}

export class TravelEngine {
  static hint: string = '';

  static login(store: AppStore, account: string, password: string): CheckResult {
    const key = account.trim();
    if (key.length === 0 || password.length === 0) {
      return fail('请输入账号和密码');
    }
    if (password.length < 8 || password.length > 32) {
      return fail('密码长度需要在 8 到 32 位');
    }
    const guard = TravelEngine.guardOf(store, key);
    const now = Date.now();
    if (guard.lockedUntil > now) {
      const left = Math.ceil((guard.lockedUntil - now) / 60000);
      return fail(`账号已锁定，请 ${left} 分钟后再试`);
    }
    const user = store.findUserByAccount(key);
    if (user !== null && !user.active) {
      return fail('账号已停用');
    }
    if (user === null || user.password !== password) {
      guard.fails = guard.fails + 1;
      if (guard.fails >= RuleConfig.lockFails) {
        guard.lockedUntil = now + RuleConfig.lockMs;
        guard.fails = 0;
        return fail('账号已锁定，请 15 分钟后再试');
      }
      return fail('账号或密码错误');
    }
    guard.fails = 0;
    guard.lockedUntil = 0;
    store.userId = user.id;
    store.frames = [];
    store.tab = 0;
    store.selectedTripId = '';
    store.selectedExpenseId = '';
    if (hasRole(user, RoleCode.cashier)) {
      store.expenseFilter = '待打款';
    } else if (hasRole(user, RoleCode.finance)) {
      store.expenseFilter = '待我审核';
    } else {
      store.expenseFilter = '全部';
    }
    TravelEngine.rollDates(store);
    store.banner = `${user.name}，欢迎回来`;
    store.touch();
    return done('登录成功');
  }

  static logout(store: AppStore): void {
    store.userId = '';
    store.frames = [];
    store.tab = 0;
    store.banner = '';
    store.touch();
  }

  static createTrip(store: AppStore, userId: string, supplement: boolean): CheckResult {
    const user = store.findUser(userId);
    if (user === null) {
      return fail('请先登录');
    }
    const trip = new Trip();
    trip.id = store.nextId('trip');
    trip.applicantId = userId;
    trip.status = 'draft';
    trip.supplement = supplement;
    trip.version = 1;
    trip.createdAt = nowText();
    trip.updatedAt = trip.createdAt;
    const first = new Segment();
    first.fromCity = user.city;
    trip.segments = [first];
    const next: Trip[] = [];
    for (let i = 0; i < store.trips.length; i++) {
      next.push(store.trips[i]);
    }
    next.unshift(trip);
    store.trips = next;
    store.touch();
    const result = done('已创建草稿');
    result.dataId = trip.id;
    return result;
  }

  static saveTrip(store: AppStore, userId: string, draft: Trip): CheckResult {
    const trip = TravelEngine.editableTrip(store, userId, draft.id, draft.version);
    if (trip === null) {
      return fail(TravelEngine.hint);
    }
    if (draft.reason.trim().length === 0 && !TravelEngine.hasAnyCity(draft.segments)) {
      return fail('草稿至少填写事由或一段行程');
    }
    TravelEngine.copyTrip(trip, draft);
    trip.updatedAt = nowText();
    store.touch();
    return done('草稿已保存');
  }

  static deleteTrip(store: AppStore, userId: string, tripId: string): CheckResult {
    const trip = store.findTrip(tripId);
    if (trip === null) {
      return fail('单据不存在');
    }
    if (trip.applicantId !== userId) {
      return fail('你没有这条单据的访问权限');
    }
    if (trip.status !== 'draft' && trip.status !== 'withdrawn') {
      return fail('当前状态不能删除');
    }
    const next: Trip[] = [];
    for (let i = 0; i < store.trips.length; i++) {
      if (store.trips[i].id !== tripId) {
        next.push(store.trips[i]);
      }
    }
    store.trips = next;
    store.touch();
    return done('已删除');
  }

  static previewTrip(store: AppStore, tripId: string): CheckResult {
    const trip = store.findTrip(tripId);
    const user = trip === null ? null : store.findUser(trip.applicantId);
    if (trip === null || user === null) {
      return fail('单据不存在');
    }
    return TravelEngine.checkItinerary(store, user, trip, 'apply', '');
  }

  static submitTrip(store: AppStore, userId: string, tripId: string, version: number): CheckResult {
    const trip = TravelEngine.editableTrip(store, userId, tripId, version);
    if (trip === null) {
      return fail(TravelEngine.hint);
    }
    const user = store.findUser(userId);
    if (user === null) {
      return fail('请先登录');
    }
    const checked = TravelEngine.checkItinerary(store, user, trip, 'apply', '');
    if (!checked.ok) {
      return checked;
    }
    const previous = trip.status;
    TravelEngine.removeTasks(store, 'trip', trip.id);
    TravelEngine.spawn(store, 'trip', trip.id, checked.nodes);
    trip.overStandard = checked.over;
    trip.overItems = checked.overItems;
    trip.mealEstimate = checked.extra;
    trip.urgent = trip.startDate === todayString();
    trip.status = 'pending';
    trip.rejectedAt = '';
    if (previous !== 'draft') {
      trip.version = trip.version + 1;
    }
    trip.no = trip.no.length === 0 ? TravelEngine.nextNo(store, 'TR') : trip.no;
    trip.updatedAt = nowText();
    const first = store.currentTask('trip', trip.id);
    if (first !== null) {
      TravelEngine.notify(store, first.assigneeId, `${user.name}的出差申请待你审批`, trip.reason, 'trip', trip.id, '审批');
    }
    TravelEngine.pushLog(store, 'trip', trip.id, userId, '提交', '提交出差申请');
    store.touch();
    return done('已提交，等待审批');
  }

  static submitChange(store: AppStore, userId: string, tripId: string, draft: Trip, reason: string): CheckResult {
    const trip = store.findTrip(tripId);
    if (trip === null || trip.applicantId !== userId) {
      return fail('你没有这条单据的访问权限');
    }
    if (trip.status !== 'wait_go' && trip.status !== 'traveling') {
      return fail('当前状态不能变更');
    }
    if (TravelEngine.pendingChange(store, trip.id) !== null) {
      return fail('已有变更正在审批');
    }
    const user = store.findUser(userId);
    if (user === null) {
      return fail('请先登录');
    }
    if (reason.trim().length < RuleConfig.opinionMin) {
      return fail('请填写至少 5 个字的变更原因');
    }
    const mode = trip.status === 'traveling' ? 'change-traveling' : 'change-future';
    const probe = new Trip();
    TravelEngine.copyTrip(probe, draft);
    probe.applicantId = userId;
    probe.supplement = false;
    probe.startDate = draft.startDate;
    const checked = TravelEngine.checkItinerary(store, user, probe, mode, trip.startDate);
    if (!checked.ok) {
      return checked;
    }
    const change = new ChangeDoc();
    change.id = store.nextId('change');
    change.no = TravelEngine.nextNo(store, 'TC');
    change.tripId = trip.id;
    change.applicantId = userId;
    change.reason = reason.trim();
    change.status = 'pending';
    change.startDate = probe.startDate;
    change.endDate = probe.endDate;
    change.total = probe.total;
    change.transport = probe.transport;
    change.hotel = probe.hotel;
    change.localFee = probe.localFee;
    change.otherFee = probe.otherFee;
    change.segments = cloneSegments(probe.segments);
    change.overStandard = checked.over;
    change.overReason = probe.overReason;
    change.overItems = checked.overItems;
    change.createdAt = nowText();
    change.updatedAt = change.createdAt;
    const changes: ChangeDoc[] = [];
    for (let i = 0; i < store.changes.length; i++) {
      changes.push(store.changes[i]);
    }
    changes.unshift(change);
    store.changes = changes;
    trip.statusBeforeChange = trip.status;
    trip.status = 'changing';
    trip.updatedAt = nowText();
    TravelEngine.spawn(store, 'change', change.id, checked.nodes);
    const first = store.currentTask('change', change.id);
    if (first !== null) {
      TravelEngine.notify(store, first.assigneeId, `${user.name}的行程变更待你审批`, change.reason, 'change', change.id, '审批');
    }
    TravelEngine.pushLog(store, 'change', change.id, userId, '提交变更', change.reason);
    store.touch();
    const result = done('变更已提交');
    result.dataId = change.id;
    return result;
  }

  static requestCancel(store: AppStore, userId: string, tripId: string, reason: string): CheckResult {
    const trip = store.findTrip(tripId);
    if (trip === null || trip.applicantId !== userId) {
      return fail('你没有这条单据的访问权限');
    }
    if (trip.status === 'changing' || TravelEngine.pendingChange(store, trip.id) !== null) {
      return fail('请先撤回变更，再取消出差');
    }
    if (trip.status === 'wait_go') {
      trip.status = 'cancelled';
      trip.updatedAt = nowText();
      TravelEngine.notifyActors(store, 'trip', trip.id, '出差申请已取消', `${store.userName(userId)}取消了${trip.no}`);
      TravelEngine.pushLog(store, 'trip', trip.id, userId, '取消', '待出行直接取消');
      store.touch();
      return done('出差已取消');
    }
    if (trip.status !== 'traveling') {
      return fail('当前状态不能取消');
    }
    if (trip.cancelPending) {
      return fail('取消申请正在审批');
    }
    if (reason.trim().length < RuleConfig.opinionMin) {
      return fail('请填写至少 5 个字的取消原因');
    }
    const user = store.findUser(userId);
    if (user === null) {
      return fail('请先登录');
    }
    const nodes: ChainNode[] = [];
    const problem = TravelEngine.appendNode(store, nodes, '直属主管', user.managerId, userId, '直属主管');
    if (problem.length > 0) {
      return fail(problem);
    }
    if (nodes.length === 0) {
      return fail('没有可审批取消的主管');
    }
    trip.cancelPending = true;
    trip.updatedAt = nowText();
    TravelEngine.removeTasks(store, 'cancel', trip.id);
    TravelEngine.spawn(store, 'cancel', trip.id, nodes);
    const first = store.currentTask('cancel', trip.id);
    if (first !== null) {
      TravelEngine.notify(store, first.assigneeId, `${user.name}申请取消出差`, reason.trim(), 'cancel', trip.id, '审批');
    }
    TravelEngine.pushLog(store, 'trip', trip.id, userId, '申请取消', reason.trim());
    store.touch();
    return done('已提交取消申请');
  }

  static createExpense(store: AppStore, userId: string, tripId: string): CheckResult {
    const trip = store.findTrip(tripId);
    if (trip === null || trip.applicantId !== userId) {
      return fail('你没有这条单据的访问权限');
    }
    if (!TravelEngine.canReimburse(trip)) {
      return fail('这张出差申请现在不能报销');
    }
    if (TravelEngine.blockingExpense(store, tripId) !== null) {
      return fail('这张出差申请已经有报销单');
    }
    const windowText = TravelEngine.windowMessage(trip, 'draft', '');
    if (windowText.length > 0) {
      return fail(windowText);
    }
    const expense = new Expense();
    expense.id = store.nextId('expense');
    expense.applicantId = userId;
    expense.tripId = tripId;
    expense.status = 'draft';
    expense.version = 1;
    expense.meals = TravelEngine.buildMeals(trip);
    expense.createdAt = nowText();
    expense.updatedAt = expense.createdAt;
    const bank = TravelEngine.defaultBank(store, userId);
    if (bank !== null) {
      TravelEngine.copyBank(expense, bank);
    }
    const next: Expense[] = [];
    for (let i = 0; i < store.expenses.length; i++) {
      next.push(store.expenses[i]);
    }
    next.unshift(expense);
    store.expenses = next;
    store.touch();
    const result = done('已创建报销草稿');
    result.dataId = expense.id;
    return result;
  }

  static submitExpense(store: AppStore, userId: string, draft: Expense, version: number): CheckResult {
    const expense = store.findExpense(draft.id);
    if (expense === null || expense.applicantId !== userId) {
      return fail('你没有这条单据的访问权限');
    }
    if (expense.status !== 'draft' && expense.status !== 'rejected' && expense.status !== 'withdrawn') {
      return fail('当前状态不能提交');
    }
    if (expense.version !== version) {
      return fail('单据已被他人更新，请刷新后再处理');
    }
    const trip = store.findTrip(draft.tripId);
    if (trip === null || trip.applicantId !== userId || !TravelEngine.canReimburse(trip)) {
      return fail('这张出差申请现在不能报销');
    }
    const windowText = TravelEngine.windowMessage(trip, expense.status, expense.rejectedAt);
    if (windowText.length > 0) {
      return fail(windowText);
    }
    if (TravelEngine.otherExpense(store, trip.id, expense.id) !== null) {
      return fail('这张出差申请已经有报销单');
    }
    const user = store.findUser(userId);
    if (user === null) {
      return fail('请先登录');
    }
    const prepared = TravelEngine.prepareExpense(store, user, trip, draft);
    if (!prepared.ok) {
      return prepared;
    }
    const bank = TravelEngine.findBank(store, draft.bankId);
    if (bank === null || bank.userId !== userId || !bank.enabled) {
      return fail('请选择可用的收款账户');
    }
    const previous = expense.status;
    expense.tripId = trip.id;
    expense.note = draft.note.trim();
    expense.lines = cloneLines(draft.lines);
    expense.meals = TravelEngine.mergeMeals(trip, draft.meals);
    expense.mealAmount = TravelEngine.mealSum(expense.meals);
    expense.declareTotal = prepared.extra;
    expense.approvedTotal = prepared.extra;
    expense.invoiceChecked = false;
    expense.rejectRole = '';
    expense.no = expense.no.length === 0 ? TravelEngine.nextNo(store, 'EX') : expense.no;
    TravelEngine.copyBank(expense, bank);
    for (let i = 0; i < expense.lines.length; i++) {
      expense.lines[i].approved = expense.lines[i].amount;
      expense.lines[i].cutReason = '';
    }
    TravelEngine.removeTasks(store, 'expense', expense.id);
    TravelEngine.spawn(store, 'expense', expense.id, prepared.nodes);
    expense.status = 'pending';
    if (previous !== 'draft') {
      expense.version = expense.version + 1;
    }
    expense.updatedAt = nowText();
    const first = store.currentTask('expense', expense.id);
    if (first !== null) {
      TravelEngine.notify(store, first.assigneeId, `${user.name}的报销单待你审批`, trip.reason, 'expense', expense.id, '报销');
    }
    TravelEngine.pushLog(store, 'expense', expense.id, userId, '提交', '提交报销');
    store.touch();
    return done('报销已提交');
  }

  static approve(store: AppStore, userId: string, taskId: string, version: number, comment: string): CheckResult {
    const task = store.findTask(taskId);
    if (task === null || task.status !== 'pending' || task.assigneeId !== userId) {
      return fail('你不是当前审批人');
    }
    if (task.nodeName === '财务审核') {
      return fail('请在报销详情核验票据后通过');
    }
    const mismatch = TravelEngine.matchVersion(store, task.docType, task.docId, version);
    if (mismatch.length > 0) {
      return fail(mismatch);
    }
    task.status = 'approved';
    task.comment = comment.trim();
    task.actedAt = nowText();
    const next = TravelEngine.activateNext(store, task.docType, task.docId);
    if (task.docType === 'trip') {
      return TravelEngine.afterTripNode(store, userId, task, next);
    }
    if (task.docType === 'change') {
      return TravelEngine.afterChangeNode(store, userId, task, next);
    }
    if (task.docType === 'cancel') {
      return TravelEngine.afterCancelNode(store, userId, task);
    }
    return TravelEngine.afterExpenseNode(store, userId, task, next);
  }

  static reject(store: AppStore, userId: string, taskId: string, version: number, comment: string): CheckResult {
    const task = store.findTask(taskId);
    if (task === null || task.status !== 'pending' || task.assigneeId !== userId) {
      return fail('你不是当前审批人');
    }
    if (comment.trim().length < RuleConfig.opinionMin) {
      return fail('请填写至少 5 个字的驳回原因');
    }
    const mismatch = TravelEngine.matchVersion(store, task.docType, task.docId, version);
    if (mismatch.length > 0) {
      return fail(mismatch);
    }
    task.status = 'rejected';
    task.comment = comment.trim();
    task.actedAt = nowText();
    TravelEngine.closeWaiting(store, task.docType, task.docId);
    if (task.docType === 'trip') {
      const trip = store.findTrip(task.docId);
      if (trip === null) {
        return fail('单据不存在');
      }
      trip.status = 'rejected';
      trip.rejectedAt = nowText();
      trip.version = trip.version + 1;
      trip.updatedAt = trip.rejectedAt;
      TravelEngine.notify(store, trip.applicantId, '你的出差申请已被驳回', comment.trim(), 'trip', trip.id, '审批');
    } else if (task.docType === 'change') {
      const change = store.findChange(task.docId);
      if (change === null) {
        return fail('单据不存在');
      }
      change.status = 'rejected';
      const linked = store.findTrip(change.tripId);
      if (linked !== null) {
        linked.status = linked.statusBeforeChange;
        linked.statusBeforeChange = '';
        linked.updatedAt = nowText();
      }
      TravelEngine.notify(store, change.applicantId, '行程变更已被驳回', comment.trim(), 'change', change.id, '审批');
    } else if (task.docType === 'cancel') {
      const trip = store.findTrip(task.docId);
      if (trip === null) {
        return fail('单据不存在');
      }
      trip.cancelPending = false;
      trip.updatedAt = nowText();
      TravelEngine.notify(store, trip.applicantId, '取消出差已被驳回', comment.trim(), 'trip', trip.id, '审批');
    } else {
      const expense = store.findExpense(task.docId);
      if (expense === null) {
        return fail('单据不存在');
      }
      expense.status = 'rejected';
      expense.rejectRole = task.nodeName === '财务审核' ? 'finance' : 'manager';
      expense.rejectedAt = nowText();
      expense.version = expense.version + 1;
      expense.invoiceChecked = false;
      for (let i = 0; i < expense.lines.length; i++) {
        expense.lines[i].approved = expense.lines[i].amount;
        expense.lines[i].cutReason = '';
      }
      expense.approvedTotal = expense.declareTotal;
      expense.updatedAt = expense.rejectedAt;
      const title = expense.rejectRole === 'finance' ? '你的报销被财务驳回' : '你的报销已被驳回';
      TravelEngine.notify(store, expense.applicantId, title, comment.trim(), 'expense', expense.id, '报销');
    }
    TravelEngine.pushLog(store, task.docType, task.docId, userId, '驳回', comment.trim());
    store.touch();
    return done('已驳回');
  }

  static transfer(store: AppStore, userId: string, taskId: string, targetId: string, reason: string): CheckResult {
    const task = store.findTask(taskId);
    if (task === null || task.status !== 'pending' || task.assigneeId !== userId) {
      return fail('你不是当前审批人');
    }
    if (task.transferCount >= 1) {
      return fail('这个节点已经转交过');
    }
    if (reason.trim().length < RuleConfig.opinionMin) {
      return fail('请填写至少 5 个字的转交原因');
    }
    const target = store.findUser(targetId);
    if (target === null || !target.active) {
      return fail('请选择在职同事');
    }
    const applicant = TravelEngine.docApplicant(store, task.docType, task.docId);
    if (target.id === applicant) {
      return fail('不能转交给申请人');
    }
    if (target.id === userId) {
      return fail('不能转交给自己');
    }
    const fromName = store.userName(userId);
    task.assigneeId = target.id;
    task.transferCount = task.transferCount + 1;
    task.transferFrom = fromName;
    TravelEngine.notify(store, target.id, '有单据转交给你', reason.trim(), task.docType, task.docId, '审批');
    if (applicant.length > 0) {
      TravelEngine.notify(store, applicant, '审批人已转交', `${fromName}转交给${target.name}`, task.docType, task.docId, '审批');
    }
    TravelEngine.pushLog(store, task.docType, task.docId, userId, '转交', `${fromName}转交给${target.name}：${reason.trim()}`);
    store.touch();
    return done(`已转交给${target.name}`);
  }

  static withdraw(store: AppStore, userId: string, docType: string, docId: string): CheckResult {
    if (docType === 'trip') {
      const trip = store.findTrip(docId);
      if (trip === null || trip.applicantId !== userId) {
        return fail('你没有这条单据的访问权限');
      }
      if (trip.status !== 'pending') {
        return fail('当前状态不能撤回');
      }
      TravelEngine.notifyActors(store, 'trip', trip.id, '出差申请已撤回', `${store.userName(userId)}撤回了${trip.no}`);
      TravelEngine.closeWaiting(store, 'trip', trip.id);
      TravelEngine.closePending(store, 'trip', trip.id);
      trip.status = 'withdrawn';
      trip.version = trip.version + 1;
      trip.updatedAt = nowText();
      TravelEngine.pushLog(store, 'trip', trip.id, userId, '撤回', '');
      store.touch();
      return done('已撤回');
    }
    if (docType === 'expense') {
      const expense = store.findExpense(docId);
      if (expense === null || expense.applicantId !== userId) {
        return fail('你没有这条单据的访问权限');
      }
      if (expense.status !== 'pending' && expense.status !== 'finance') {
        return fail('当前状态不能撤回');
      }
      TravelEngine.notifyActors(store, 'expense', expense.id, '报销单已撤回', `${store.userName(userId)}撤回了报销`);
      TravelEngine.closeWaiting(store, 'expense', expense.id);
      TravelEngine.closePending(store, 'expense', expense.id);
      expense.status = 'withdrawn';
      expense.version = expense.version + 1;
      expense.updatedAt = nowText();
      store.touch();
      return done('已撤回');
    }
    const change = store.findChange(docId);
    if (change === null || change.applicantId !== userId || change.status !== 'pending') {
      return fail('当前变更不能撤回');
    }
    change.status = 'withdrawn';
    const trip = store.findTrip(change.tripId);
    if (trip !== null) {
      trip.status = trip.statusBeforeChange;
      trip.statusBeforeChange = '';
      trip.updatedAt = nowText();
    }
    TravelEngine.closeWaiting(store, 'change', change.id);
    TravelEngine.closePending(store, 'change', change.id);
    store.touch();
    return done('变更已撤回');
  }

  static urge(store: AppStore, userId: string, docType: string, docId: string): CheckResult {
    if (TravelEngine.docApplicant(store, docType, docId) !== userId) {
      return fail('只有申请人可以催办');
    }
    const task = store.currentTask(docType, docId);
    if (task === null) {
      return fail('当前没有待办人');
    }
    const today = todayString();
    if (task.urgeDate === today) {
      return fail('今天已经催办过');
    }
    task.urgeDate = today;
    TravelEngine.notify(store, task.assigneeId, `${store.userName(userId)}提醒你处理单据`, '请尽快审批', docType, docId, '审批');
    store.touch();
    return done('已催办');
  }

  static financePass(store: AppStore, userId: string, expenseId: string, version: number, lines: ExpenseLine[],
    checked: boolean): CheckResult {
    const expense = store.findExpense(expenseId);
    if (expense === null) {
      return fail('单据不存在');
    }
    if (expense.version !== version) {
      return fail('单据已被他人更新，请刷新后再处理');
    }
    const task = store.currentTask('expense', expense.id);
    if (task === null || task.assigneeId !== userId || task.nodeName !== '财务审核') {
      return fail('你不是当前财务审核人');
    }
    if (!checked) {
      return fail('请先确认已核验票据');
    }
    let approved = expense.mealAmount;
    for (let i = 0; i < expense.lines.length; i++) {
      const source = TravelEngine.findLine(lines, expense.lines[i].id);
      if (source === null) {
        return fail('费用行已变化，请返回后重试');
      }
      const value = cents(source.approved);
      if (value < 0 || value - expense.lines[i].amount > 0.001) {
        return fail('核准金额不能高于申报金额，也不能为负');
      }
      if (expense.lines[i].amount - value > 0.001 && source.cutReason.trim().length < RuleConfig.opinionMin) {
        return fail('核减需要填写至少 5 个字的原因');
      }
      expense.lines[i].approved = value;
      expense.lines[i].cutReason = source.cutReason.trim();
      approved = cents(approved + value);
    }
    task.status = 'approved';
    task.comment = '审核通过';
    task.actedAt = nowText();
    expense.invoiceChecked = true;
    expense.approvedTotal = approved;
    expense.status = 'pay';
    expense.version = expense.version + 1;
    expense.updatedAt = nowText();
    const cashier = TravelEngine.findRole(store, RoleCode.cashier);
    if (cashier !== null) {
      TravelEngine.notify(store, cashier.id, '有报销单待打款', `${store.userName(expense.applicantId)}的报销已审核`,
        'expense', expense.id, '报销');
    }
    TravelEngine.notify(store, expense.applicantId, '报销已通过财务审核', `核准金额 ${money(approved)} 元，等待打款`,
      'expense', expense.id, '报销');
    TravelEngine.pushLog(store, 'expense', expense.id, userId, '财务通过', `核准 ${money(approved)} 元`);
    store.touch();
    return done('已通过，等待打款');
  }

  static pay(store: AppStore, userId: string, expenseId: string, version: number, payDate: string,
    serial: string): CheckResult {
    const user = store.findUser(userId);
    if (user === null || !hasRole(user, RoleCode.cashier)) {
      return fail('只有出纳可以确认打款');
    }
    const expense = store.findExpense(expenseId);
    if (expense === null) {
      return fail('单据不存在');
    }
    if (expense.applicantId === userId) {
      return fail('不能给自己的单据确认打款');
    }
    if (expense.status !== 'pay') {
      return fail('当前状态不能打款');
    }
    if (expense.version !== version) {
      return fail('单据已被他人更新，请刷新后再处理');
    }
    if (!isDateText(payDate) || payDate > todayString()) {
      return fail('付款日期不能晚于今天');
    }
    const flow = serial.trim();
    if (flow.length < 6 || flow.length > 64) {
      return fail('请填写 6 到 64 位流水号');
    }
    expense.status = 'paid';
    expense.payDate = payDate;
    expense.paySerial = flow;
    expense.version = expense.version + 1;
    expense.updatedAt = nowText();
    const trip = store.findTrip(expense.tripId);
    if (trip !== null) {
      trip.status = 'settled';
      trip.updatedAt = nowText();
    }
    TravelEngine.notify(store, expense.applicantId, '报销款已支付', `流水号 ${flow}`, 'expense', expense.id, '报销');
    TravelEngine.pushLog(store, 'expense', expense.id, userId, '打款', flow);
    store.touch();
    return done('已确认打款');
  }

  static addBank(store: AppStore, userId: string, bankName: string, branch: string, cardNo: string): CheckResult {
    const user = store.findUser(userId);
    if (user === null) {
      return fail('请先登录');
    }
    if (bankName.length === 0) {
      return fail('请选择开户银行');
    }
    if (!TravelEngine.digits(cardNo, 12, 19)) {
      return fail('银行卡号需要是 12 到 19 位数字');
    }
    let count = 0;
    for (let i = 0; i < store.banks.length; i++) {
      if (store.banks[i].userId === userId) {
        count++;
      }
    }
    if (count >= RuleConfig.maxBanks) {
      return fail('最多保存 5 张银行卡');
    }
    const item = new BankAccount();
    item.id = store.nextId('bank');
    item.userId = userId;
    item.accountName = user.name;
    item.bank = bankName;
    item.branch = branch.trim();
    item.tail = cardNo.substring(cardNo.length - 4);
    item.enabled = true;
    item.isDefault = TravelEngine.defaultBank(store, userId) === null;
    const next: BankAccount[] = [];
    for (let i = 0; i < store.banks.length; i++) {
      next.push(store.banks[i]);
    }
    next.push(item);
    store.banks = next;
    store.touch();
    return done('账户已保存，只显示后四位');
  }

  static setDefaultBank(store: AppStore, userId: string, bankId: string): CheckResult {
    const target = TravelEngine.findBank(store, bankId);
    if (target === null || target.userId !== userId || !target.enabled) {
      return fail('这张卡不能设为默认');
    }
    for (let i = 0; i < store.banks.length; i++) {
      const item = store.banks[i];
      if (item.userId === userId) {
        item.isDefault = item.id === bankId;
      }
    }
    store.touch();
    return done('已设为默认账户');
  }

  static disableBank(store: AppStore, userId: string, bankId: string): CheckResult {
    const target = TravelEngine.findBank(store, bankId);
    if (target === null || target.userId !== userId) {
      return fail('你没有这张卡的访问权限');
    }
    if (target.isDefault && TravelEngine.otherEnabled(store, userId, bankId)) {
      return fail('请先把另一张卡设为默认');
    }
    target.enabled = false;
    target.isDefault = false;
    store.touch();
    return done('已停用');
  }

  static feedback(store: AppStore, userId: string, content: string): CheckResult {
    const text = content.trim();
    if (text.length < 4 || text.length > 500) {
      return fail('反馈内容需要 4 到 500 字');
    }
    const note = new FeedbackNote();
    note.id = store.nextId('fb');
    note.userId = userId;
    note.content = text;
    note.time = nowText();
    const next: FeedbackNote[] = [];
    for (let i = 0; i < store.feedbacks.length; i++) {
      next.push(store.feedbacks[i]);
    }
    next.unshift(note);
    store.feedbacks = next;
    store.touch();
    return done(`已提交，单号 ${note.id}`);
  }

  static rollDates(store: AppStore): void {
    const today = todayString();
    for (let i = 0; i < store.trips.length; i++) {
      const trip = store.trips[i];
      if (trip.status === 'wait_go' && trip.startDate.length > 0 && trip.startDate <= today) {
        trip.started = true;
        trip.startNotified = true;
        if (trip.endDate < today) {
          trip.status = 'ended';
          trip.endNotified = true;
          TravelEngine.notify(store, trip.applicantId, '你的出差已结束', '请记得报销', 'trip', trip.id, '报销');
        } else {
          trip.status = 'traveling';
          TravelEngine.notify(store, trip.applicantId, '你的出差已开始', trip.reason, 'trip', trip.id, '审批');
        }
      } else if (trip.status === 'traveling' && !trip.cancelPending && trip.endDate < today) {
        trip.status = 'ended';
        if (!trip.endNotified) {
          trip.endNotified = true;
          TravelEngine.notify(store, trip.applicantId, '你的出差已结束', '请记得报销', 'trip', trip.id, '报销');
        }
      } else if (trip.status === 'ended' && TravelEngine.blockingExpense(store, trip.id) === null) {
        TravelEngine.remind(store, trip, today);
      }
    }
  }

  static counts(store: AppStore, user: User): TodoCount {
    const count = new TodoCount();
    for (let i = 0; i < store.tasks.length; i++) {
      const task = store.tasks[i];
      if (task.assigneeId === user.id && task.status === 'pending') {
        count.approve++;
      }
    }
    for (let i = 0; i < store.trips.length; i++) {
      const trip = store.trips[i];
      if (trip.applicantId === user.id && trip.status === 'rejected') {
        count.rejected++;
      }
      if (trip.applicantId === user.id && TravelEngine.canReimburse(trip) &&
        TravelEngine.blockingExpense(store, trip.id) === null &&
        TravelEngine.windowMessage(trip, 'draft', '').length === 0) {
        count.reimburse++;
      }
    }
    for (let i = 0; i < store.expenses.length; i++) {
      const expense = store.expenses[i];
      if (expense.applicantId === user.id && expense.status === 'rejected') {
        count.rejected++;
      }
      if (expense.status === 'finance') {
        const task = store.currentTask('expense', expense.id);
        if (task !== null && task.assigneeId === user.id) {
          count.finance++;
        }
      }
      if (hasRole(user, RoleCode.cashier) && expense.status === 'pay' && expense.applicantId !== user.id) {
        count.pay++;
      }
    }
    return count;
  }

  static canSeeTrip(store: AppStore, user: User, trip: Trip): boolean {
    if (trip.applicantId === user.id || hasRole(user, RoleCode.admin)) {
      return true;
    }
    if (TravelEngine.involved(store, 'trip', trip.id, user.id)) {
      return true;
    }
    if (trip.cancelPending && TravelEngine.involved(store, 'cancel', trip.id, user.id)) {
      return true;
    }
    for (let i = 0; i < store.changes.length; i++) {
      const change = store.changes[i];
      if (change.tripId === trip.id && TravelEngine.involved(store, 'change', change.id, user.id)) {
        return true;
      }
    }
    return false;
  }

  static canSeeExpense(store: AppStore, user: User, expense: Expense): boolean {
    if (expense.applicantId === user.id || hasRole(user, RoleCode.admin)) {
      return true;
    }
    if (TravelEngine.involved(store, 'expense', expense.id, user.id)) {
      return true;
    }
    if (hasRole(user, RoleCode.cashier) && (expense.status === 'pay' || expense.status === 'paid')) {
      return expense.applicantId !== user.id;
    }
    return false;
  }

  static buildMeals(trip: Trip): MealDay[] {
    const last = trip.status === 'cancelled' ? addDays(trip.endDate, -1) : trip.endDate;
    const days = dateRange(trip.startDate, last);
    const list: MealDay[] = [];
    for (let i = 0; i < days.length; i++) {
      const cityName = TravelEngine.cityOn(trip.segments, days[i]);
      const city = findCity(cityName);
      const item = new MealDay();
      item.date = days[i];
      item.city = cityName;
      item.amount = city === null ? 80 : mealLimit(city.tier);
      item.kept = true;
      list.push(item);
    }
    return list;
  }

  static chainText(nodes: ChainNode[]): string {
    if (nodes.length === 0) {
      return '无';
    }
    let text = '';
    for (let i = 0; i < nodes.length; i++) {
      if (i > 0) {
        text = text + ' → ';
      }
      text = text + `${nodes[i].nodeName} ${nodes[i].userName}`;
    }
    return text;
  }

  private static editableTrip(store: AppStore, userId: string, tripId: string, version: number): Trip | null {
    const trip = store.findTrip(tripId);
    if (trip === null) {
      TravelEngine.hint = '单据不存在';
      return null;
    }
    if (trip.applicantId !== userId) {
      TravelEngine.hint = '你没有这条单据的访问权限';
      return null;
    }
    if (trip.status !== 'draft' && trip.status !== 'rejected' && trip.status !== 'withdrawn') {
      TravelEngine.hint = '当前状态不能编辑';
      return null;
    }
    if (trip.version !== version) {
      TravelEngine.hint = '单据已被他人更新，请刷新后再处理';
      return null;
    }
    TravelEngine.hint = '';
    return trip;
  }

  private static checkItinerary(store: AppStore, user: User, trip: Trip, mode: string,
    lockedStart: string): CheckResult {
    if (user.city.length === 0) {
      return fail('常驻城市为空，请联系管理员');
    }
    if (trip.reason.trim().length < RuleConfig.reasonMin || trip.reason.trim().length > 200) {
      return fail('事由需要 4 到 200 个字');
    }
    if (trip.segments.length === 0) {
      return fail('请至少添加一段行程');
    }
    if (!isDateText(trip.startDate) || !isDateText(trip.endDate)) {
      return fail('请按 YYYY-MM-DD 填写开始和结束日期');
    }
    if (trip.endDate < trip.startDate) {
      return fail('结束日期不能早于开始日期');
    }
    if (diffDays(trip.startDate, trip.endDate) > RuleConfig.maxSpan) {
      return fail('单次出差不能超过 30 天');
    }
    const today = todayString();
    if (mode === 'apply' && trip.startDate < today && !trip.supplement) {
      return fail('开始日期不能早于今天，已经出发请使用补申请');
    }
    if (mode === 'apply' && trip.supplement && trip.startDate >= today) {
      return fail('补申请只用于开始日期早于今天的行程');
    }
    if (mode === 'apply' && trip.supplement && trip.startDate < earliestSupplementDate(today)) {
      return fail('只能补今天之前 3 个工作日内开始的行程');
    }
    if (mode === 'apply' && trip.supplement && trip.supplementReason.trim().length < RuleConfig.overMin) {
      return fail('请填写至少 10 个字的补单原因');
    }
    if (mode === 'change-future' && trip.startDate < today) {
      return fail('开始日期不能早于今天');
    }
    if (mode === 'change-traveling' && trip.startDate !== lockedStart) {
      return fail('出差中不能修改开始日期');
    }
    if (mode === 'change-traveling' && trip.endDate < today) {
      return fail('结束日期不能早于今天');
    }
    if (trip.transport < 0 || trip.hotel < 0 || trip.localFee < 0 || trip.otherFee < 0 || trip.total < 0) {
      return fail('金额不能为负数');
    }
    for (let c = 0; c < trip.companionIds.length; c++) {
      if (trip.companionIds[c] === user.id) {
        return fail('同行人不能选择自己');
      }
      const mate = store.findUser(trip.companionIds[c]);
      if (mate === null || !mate.active) {
        return fail('同行人不存在或已停用');
      }
    }
    const nights = diffDays(trip.startDate, trip.endDate);
    let stay = 0;
    let cross = false;
    const overItems: string[] = [];
    let hotelCap = 0;
    for (let i = 0; i < trip.segments.length; i++) {
      const seg = trip.segments[i];
      if (findCity(seg.fromCity) === null || findCity(seg.toCity) === null) {
        return fail('请从城市列表中选择城市');
      }
      if (!isDateText(seg.date)) {
        return fail('请填写每一段的出发日期');
      }
      if (i > 0 && seg.date < trip.segments[i - 1].date) {
        return fail('后一段出发日期不能早于前一段');
      }
      if (needsSeat(seg.mode) && !TravelEngine.knownSeat(seg.mode, seg.seat)) {
        return fail('请选择交通席别');
      }
      if (seg.stayNights < 0) {
        return fail('住宿夜数不能为负');
      }
      stay += seg.stayNights;
      const city = findCity(seg.toCity);
      if (city !== null && city.province !== user.province) {
        cross = true;
      }
      if (city !== null) {
        hotelCap += seg.stayNights * hotelLimit(user.level, city.tier);
      }
      if (needsSeat(seg.mode) && seatTooHigh(user.level, seg.mode, seg.seat)) {
        overItems.push(`${seg.fromCity}到${seg.toCity}的${seg.seat}高于${user.level}标准`);
      }
    }
    if (stay !== nights) {
      return fail('住宿夜数之和需要等于行程夜数');
    }
    if (nights === 0 && trip.hotel > 0) {
      return fail('当日往返不能申报住宿');
    }
    if (trip.hotel - hotelCap > 0.001) {
      overItems.push(`住宿预计 ${money(trip.hotel)} 元，标准上限 ${money(hotelCap)} 元`);
    }
    const chain = TravelEngine.tripChain(store, user, trip.total, nights + 1, cross, overItems.length > 0);
    if (!chain.ok) {
      return chain;
    }
    if (overItems.length > 0 && trip.overReason.trim().length < RuleConfig.overMin) {
      const denied = fail('存在超标项，请填写至少 10 个字的原因');
      denied.over = true;
      denied.overItems = overItems;
      denied.nodes = chain.nodes;
      return denied;
    }
    const result = done(`餐补预估 ${money(TravelEngine.topMeal(trip.segments) * (nights + 1))} 元`);
    result.over = overItems.length > 0;
    result.overItems = overItems;
    result.nodes = chain.nodes;
    result.extra = TravelEngine.topMeal(trip.segments) * (nights + 1);
    return result;
  }

  private static tripChain(store: AppStore, user: User, total: number, days: number, cross: boolean,
    over: boolean): CheckResult {
    const nodes: ChainNode[] = [];
    const managerError = TravelEngine.appendNode(store, nodes, '直属主管', user.managerId, user.id, '直属主管');
    if (managerError.length > 0) {
      return fail(managerError);
    }
    if (total > RuleConfig.amountDept || days > RuleConfig.dayDept || cross || over) {
      const deptError = TravelEngine.appendNode(store, nodes, '部门负责人', user.deptHeadId, user.id, '部门负责人');
      if (deptError.length > 0) {
        return fail(deptError);
      }
    }
    if (total > RuleConfig.amountExec) {
      const execError = TravelEngine.appendNode(store, nodes, '分管领导', user.executiveId, user.id, '分管领导');
      if (execError.length > 0) {
        return fail(execError);
      }
    }
    if (nodes.length === 0) {
      return fail('审批链上没有可用审批人');
    }
    const result = done('');
    result.nodes = nodes;
    return result;
  }

  private static prepareExpense(store: AppStore, user: User, trip: Trip, draft: Expense): CheckResult {
    const meals = TravelEngine.mergeMeals(trip, draft.meals);
    const mealAmount = TravelEngine.mealSum(meals);
    if (draft.lines.length === 0 && mealAmount <= 0) {
      return fail('请添加费用，或保留餐补');
    }
    const seen: string[] = [];
    let lineSum = 0;
    let over = false;
    const localKeys: string[] = [];
    const localTotals: number[] = [];
    for (let i = 0; i < draft.lines.length; i++) {
      const line = draft.lines[i];
      if (line.kind !== '交通' && line.kind !== '住宿' && line.kind !== '市内交通' && line.kind !== '其他') {
        return fail('请选择费用类型');
      }
      if (!(line.amount > 0)) {
        return fail('费用金额需要大于 0');
      }
      if (!isDateText(line.date)) {
        return fail('请填写费用发生日期');
      }
      if (line.kind === '交通') {
        const earliest = addDays(trip.startDate, -30);
        if (line.date < earliest || line.date > trip.endDate) {
          return fail('交通票日期需要在出发前 30 天到行程结束之间');
        }
        const mode = TravelEngine.modeOfSeat(line.seat);
        if (mode.length === 0) {
          return fail('请选择交通席别');
        }
        line.over = seatTooHigh(user.level, mode, line.seat);
      } else if (line.date < trip.startDate || line.date > trip.endDate) {
        return fail('费用日期需要落在出差日期内');
      }
      if ((line.kind === '住宿' || line.kind === '市内交通') && findCity(line.city) === null) {
        return fail('请选择费用发生城市');
      }
      if (line.kind === '住宿') {
        if (line.nights <= 0) {
          return fail('请填写住宿夜数');
        }
        const city = findCity(line.city);
        const cap = city === null ? 0 : hotelLimit(user.level, city.tier) * line.nights;
        line.over = line.amount - cap > 0.001;
      }
      if (line.kind === '市内交通') {
        const key = `${line.date}|${line.city}`;
        let index = -1;
        for (let k = 0; k < localKeys.length; k++) {
          if (localKeys[k] === key) {
            index = k;
          }
        }
        if (index < 0) {
          localKeys.push(key);
          localTotals.push(line.amount);
        } else {
          localTotals[index] = localTotals[index] + line.amount;
        }
      }
      if (line.over) {
        over = true;
        if (line.overReason.trim().length < RuleConfig.overMin) {
          return fail('超标费用请填写至少 10 个字的原因');
        }
      }
      if (line.fileName.length === 0) {
        return fail('除餐补外，每一行都需要票据影像');
      }
      if (!/^[A-Za-z0-9]{8,20}$/.test(line.invoiceNo)) {
        return fail('发票号码需要是 8 到 20 位字母或数字');
      }
      if (!isDateText(line.invoiceDate) || line.invoiceDate > todayString()) {
        return fail('开票日期不能晚于今天');
      }
      if (!TravelEngine.titleOk(line.buyer)) {
        return fail('发票抬头必须是本公司全称');
      }
      for (let s = 0; s < seen.length; s++) {
        if (seen[s] === line.invoiceNo) {
          return fail(`发票号码 ${line.invoiceNo} 在本单重复`);
        }
      }
      seen.push(line.invoiceNo);
      const used = TravelEngine.invoiceOwner(store, draft.id, line.invoiceNo);
      if (used.length > 0) {
        return fail(`发票号码 ${line.invoiceNo} 已被报销单 ${used} 使用`);
      }
      lineSum = cents(lineSum + line.amount);
    }
    for (let i = 0; i < localKeys.length; i++) {
      const parts = localKeys[i].split('|');
      const cityName = parts.length > 1 ? parts[1] : '';
      const city = findCity(cityName);
      const cap = city === null ? 80 : localLimit(city.tier);
      if (localTotals[i] - cap <= 0.001) {
        continue;
      }
      over = true;
      for (let n = 0; n < draft.lines.length; n++) {
        const line = draft.lines[n];
        if (line.kind === '市内交通' && `${line.date}|${line.city}` === localKeys[i]) {
          line.over = true;
          if (line.overReason.trim().length < RuleConfig.overMin) {
            return fail('市内交通超标，请填写至少 10 个字的原因');
          }
        }
      }
    }
    const declare = cents(lineSum + mealAmount);
    const needDept = over || (trip.total > 0 && declare > cents(trip.total * RuleConfig.deviation));
    if (trip.total > 0 && declare > cents(trip.total * RuleConfig.deviation) &&
      draft.note.trim().length < RuleConfig.overMin) {
      return fail('报销总额超过申请预计 20%，请填写至少 10 个字的说明');
    }
    const nodes: ChainNode[] = [];
    const managerError = TravelEngine.appendNode(store, nodes, '直属主管', user.managerId, user.id, '直属主管');
    if (managerError.length > 0) {
      return fail(managerError);
    }
    if (needDept) {
      const deptError = TravelEngine.appendNode(store, nodes, '部门负责人', user.deptHeadId, user.id, '部门负责人');
      if (deptError.length > 0) {
        return fail(deptError);
      }
    }
    const finance = TravelEngine.findRole(store, RoleCode.finance);
    if (finance === null) {
      return fail('没有财务审核人，请联系管理员');
    }
    if (finance.id === user.id) {
      return fail('财务审核人不能审批自己的报销，请联系管理员');
    }
    const financeNode = new ChainNode();
    financeNode.nodeName = '财务审核';
    financeNode.userId = finance.id;
    financeNode.userName = finance.name;
    nodes.push(financeNode);
    const result = done('可以提交');
    result.nodes = nodes;
    result.over = over;
    result.extra = declare;
    return result;
  }

  private static afterTripNode(store: AppStore, userId: string, task: ApprovalTask, next: ApprovalTask | null): CheckResult {
    const trip = store.findTrip(task.docId);
    if (trip === null) {
      return fail('单据不存在');
    }
    trip.version++;
    trip.updatedAt = nowText();
    if (next === null) {
      TravelEngine.placeTrip(trip);
      TravelEngine.notify(store, trip.applicantId, '你的出差申请已通过', trip.no, 'trip', trip.id, '审批');
    } else {
      TravelEngine.notify(store, trip.applicantId, `${store.userName(userId)}已同意`,
        `等待${store.userName(next.assigneeId)}审批`, 'trip', trip.id, '审批');
      TravelEngine.notify(store, next.assigneeId, `${store.userName(trip.applicantId)}的出差申请待你审批`, trip.reason,
        'trip', trip.id, '审批');
    }
    TravelEngine.pushLog(store, 'trip', trip.id, userId, '同意', task.comment);
    store.touch();
    return done('已同意');
  }

  private static afterChangeNode(store: AppStore, userId: string, task: ApprovalTask,
    next: ApprovalTask | null): CheckResult {
    const change = store.findChange(task.docId);
    if (change === null) {
      return fail('单据不存在');
    }
    const trip = store.findTrip(change.tripId);
    if (trip === null) {
      return fail('出差申请不存在');
    }
    if (next === null) {
      change.status = 'approved';
      trip.startDate = change.startDate;
      trip.endDate = change.endDate;
      trip.transport = change.transport;
      trip.hotel = change.hotel;
      trip.localFee = change.localFee;
      trip.otherFee = change.otherFee;
      trip.total = change.total;
      trip.segments = cloneSegments(change.segments);
      trip.overStandard = change.overStandard;
      trip.overReason = change.overReason;
      trip.overItems = change.overItems;
      trip.statusBeforeChange = '';
      trip.version++;
      TravelEngine.placeTrip(trip);
      trip.updatedAt = nowText();
      TravelEngine.notify(store, trip.applicantId, '行程变更已通过', change.no, 'trip', trip.id, '审批');
    } else {
      TravelEngine.notify(store, next.assigneeId, '行程变更待你审批', change.reason, 'change', change.id, '审批');
    }
    TravelEngine.pushLog(store, 'change', change.id, userId, '同意', task.comment);
    store.touch();
    return done('已同意');
  }

  private static afterCancelNode(store: AppStore, userId: string, task: ApprovalTask): CheckResult {
    const trip = store.findTrip(task.docId);
    if (trip === null) {
      return fail('单据不存在');
    }
    const today = todayString();
    if (trip.endDate > today) {
      trip.endDate = today;
    }
    trip.cancelPending = false;
    trip.status = 'cancelled';
    trip.version++;
    trip.updatedAt = nowText();
    TravelEngine.notify(store, trip.applicantId, '取消出差已通过', '已发生的费用仍可报销', 'trip', trip.id, '审批');
    TravelEngine.pushLog(store, 'trip', trip.id, userId, '同意取消', '');
    store.touch();
    return done('已同意取消');
  }

  private static afterExpenseNode(store: AppStore, userId: string, task: ApprovalTask,
    next: ApprovalTask | null): CheckResult {
    const expense = store.findExpense(task.docId);
    if (expense === null) {
      return fail('单据不存在');
    }
    expense.version++;
    expense.updatedAt = nowText();
    if (next !== null && next.nodeName === '财务审核') {
      expense.status = 'finance';
    }
    if (next !== null) {
      const title = next.nodeName === '财务审核' ? '有报销单待审核' : '有报销单待你审批';
      TravelEngine.notify(store, next.assigneeId, title, store.userName(expense.applicantId), 'expense', expense.id, '报销');
    }
    TravelEngine.notify(store, expense.applicantId, `${store.userName(userId)}已同意报销`, expense.no, 'expense',
      expense.id, '报销');
    TravelEngine.pushLog(store, 'expense', expense.id, userId, '同意', task.comment);
    store.touch();
    return done('已同意');
  }

  private static placeTrip(trip: Trip): void {
    const today = todayString();
    if (trip.startDate > today) {
      trip.status = 'wait_go';
      return;
    }
    trip.started = true;
    trip.startNotified = true;
    if (trip.endDate < today) {
      trip.status = 'ended';
      trip.endNotified = true;
      return;
    }
    trip.status = 'traveling';
  }

  private static remind(store: AppStore, trip: Trip, today: string): void {
    if (!trip.remind7 && today >= addDays(trip.endDate, 7)) {
      trip.remind7 = true;
      TravelEngine.notify(store, trip.applicantId, '出差已结束，请记得报销', trip.no, 'trip', trip.id, '报销');
    }
    if (!trip.remind20 && today >= addDays(trip.endDate, 20)) {
      trip.remind20 = true;
      TravelEngine.notify(store, trip.applicantId, '报销期限临近', '结束后 30 天内需要提交', 'trip', trip.id, '报销');
    }
    if (!trip.deadlineNotified && today > addDays(trip.endDate, RuleConfig.reimburseDays)) {
      trip.deadlineNotified = true;
      TravelEngine.notify(store, trip.applicantId, '已超过报销期限', trip.no, 'trip', trip.id, '系统');
    }
  }

  private static copyTrip(target: Trip, draft: Trip): void {
    target.reason = draft.reason.trim();
    target.companionIds = draft.companionIds;
    target.supplementReason = draft.supplementReason.trim();
    target.startDate = draft.startDate;
    target.endDate = draft.endDate;
    target.transport = cents(draft.transport);
    target.hotel = cents(draft.hotel);
    target.localFee = cents(draft.localFee);
    target.otherFee = cents(draft.otherFee);
    target.manualTotal = draft.manualTotal;
    target.total = draft.manualTotal ? cents(draft.total) :
      cents(draft.transport + draft.hotel + draft.localFee + draft.otherFee);
    target.overReason = draft.overReason.trim();
    target.segments = cloneSegments(draft.segments);
  }

  private static appendNode(store: AppStore, nodes: ChainNode[], nodeName: string, personId: string,
    applicantId: string, missingLabel: string): string {
    if (personId.length === 0) {
      return `没有${missingLabel}，请联系管理员补全任职`;
    }
    const person = store.findUser(personId);
    if (person === null || !person.active) {
      return `${missingLabel}不在职，请联系管理员`;
    }
    if (personId === applicantId) {
      return '';
    }
    for (let i = 0; i < nodes.length; i++) {
      if (nodes[i].userId === personId) {
        return '';
      }
    }
    const node = new ChainNode();
    node.nodeName = nodeName;
    node.userId = person.id;
    node.userName = person.name;
    nodes.push(node);
    return '';
  }

  private static spawn(store: AppStore, docType: string, docId: string, nodes: ChainNode[]): void {
    const next: ApprovalTask[] = [];
    for (let i = 0; i < store.tasks.length; i++) {
      next.push(store.tasks[i]);
    }
    for (let i = 0; i < nodes.length; i++) {
      const task = new ApprovalTask();
      task.id = store.nextId('task');
      task.docType = docType;
      task.docId = docId;
      task.order = i + 1;
      task.nodeName = nodes[i].nodeName;
      task.assigneeId = nodes[i].userId;
      task.status = i === 0 ? 'pending' : 'waiting';
      next.push(task);
    }
    store.tasks = next;
  }

  private static activateNext(store: AppStore, docType: string, docId: string): ApprovalTask | null {
    let found: ApprovalTask | null = null;
    let order = 9999;
    for (let i = 0; i < store.tasks.length; i++) {
      const task = store.tasks[i];
      if (task.docType === docType && task.docId === docId && task.status === 'waiting' && task.order < order) {
        found = task;
        order = task.order;
      }
    }
    if (found !== null) {
      found.status = 'pending';
    }
    return found;
  }

  private static removeTasks(store: AppStore, docType: string, docId: string): void {
    const next: ApprovalTask[] = [];
    for (let i = 0; i < store.tasks.length; i++) {
      const task = store.tasks[i];
      if (!(task.docType === docType && task.docId === docId)) {
        next.push(task);
      }
    }
    store.tasks = next;
  }

  private static closeWaiting(store: AppStore, docType: string, docId: string): void {
    for (let i = 0; i < store.tasks.length; i++) {
      const task = store.tasks[i];
      if (task.docType === docType && task.docId === docId && task.status === 'waiting') {
        task.status = 'closed';
      }
    }
  }

  private static closePending(store: AppStore, docType: string, docId: string): void {
    for (let i = 0; i < store.tasks.length; i++) {
      const task = store.tasks[i];
      if (task.docType === docType && task.docId === docId && task.status === 'pending') {
        task.status = 'closed';
      }
    }
  }

  private static notify(store: AppStore, userId: string, title: string, body: string, docType: string, docId: string,
    category: string): void {
    if (userId.length === 0) {
      return;
    }
    const message = new AppMessage();
    message.id = store.nextId('msg');
    message.userId = userId;
    message.title = title;
    message.body = body;
    message.docType = docType;
    message.docId = docId;
    message.category = category;
    message.time = nowText();
    const next: AppMessage[] = [];
    next.push(message);
    for (let i = 0; i < store.messages.length; i++) {
      next.push(store.messages[i]);
    }
    store.messages = next;
  }

  private static notifyActors(store: AppStore, docType: string, docId: string, title: string, body: string): void {
    for (let i = 0; i < store.tasks.length; i++) {
      const task = store.tasks[i];
      if (task.docType === docType && task.docId === docId &&
        (task.status === 'approved' || task.status === 'pending')) {
        TravelEngine.notify(store, task.assigneeId, title, body, docType, docId, '审批');
      }
    }
  }

  private static pushLog(store: AppStore, docType: string, docId: string, userId: string, action: string,
    comment: string): void {
    const row = new ActionLog();
    row.id = store.nextId('log');
    row.docType = docType;
    row.docId = docId;
    row.userId = userId;
    row.action = action;
    row.comment = comment;
    row.time = nowText();
    const next: ActionLog[] = [];
    next.push(row);
    for (let i = 0; i < store.logs.length; i++) {
      next.push(store.logs[i]);
    }
    store.logs = next;
  }

  private static guardOf(store: AppStore, account: string): LoginGuard {
    for (let i = 0; i < store.guards.length; i++) {
      if (store.guards[i].account === account) {
        return store.guards[i];
      }
    }
    const guard = new LoginGuard();
    guard.account = account;
    const next: LoginGuard[] = [];
    for (let i = 0; i < store.guards.length; i++) {
      next.push(store.guards[i]);
    }
    next.push(guard);
    store.guards = next;
    return guard;
  }

  private static findRole(store: AppStore, role: string): User | null {
    for (let i = 0; i < store.users.length; i++) {
      if (store.users[i].active && hasRole(store.users[i], role)) {
        return store.users[i];
      }
    }
    return null;
  }

  private static findBank(store: AppStore, id: string): BankAccount | null {
    for (let i = 0; i < store.banks.length; i++) {
      if (store.banks[i].id === id) {
        return store.banks[i];
      }
    }
    return null;
  }

  private static defaultBank(store: AppStore, userId: string): BankAccount | null {
    for (let i = 0; i < store.banks.length; i++) {
      const item = store.banks[i];
      if (item.userId === userId && item.enabled && item.isDefault) {
        return item;
      }
    }
    return null;
  }

  private static otherEnabled(store: AppStore, userId: string, bankId: string): boolean {
    for (let i = 0; i < store.banks.length; i++) {
      const item = store.banks[i];
      if (item.userId === userId && item.enabled && item.id !== bankId) {
        return true;
      }
    }
    return false;
  }

  private static copyBank(expense: Expense, bank: BankAccount): void {
    expense.bankId = bank.id;
    expense.bankName = bank.bank;
    expense.bankTail = bank.tail;
    expense.accountName = bank.accountName;
  }

  private static findLine(lines: ExpenseLine[], id: string): ExpenseLine | null {
    for (let i = 0; i < lines.length; i++) {
      if (lines[i].id === id) {
        return lines[i];
      }
    }
    return null;
  }

  private static pendingChange(store: AppStore, tripId: string): ChangeDoc | null {
    for (let i = 0; i < store.changes.length; i++) {
      if (store.changes[i].tripId === tripId && store.changes[i].status === 'pending') {
        return store.changes[i];
      }
    }
    return null;
  }

  private static blockingExpense(store: AppStore, tripId: string): Expense | null {
    for (let i = 0; i < store.expenses.length; i++) {
      const expense = store.expenses[i];
      if (expense.tripId === tripId && expense.status !== 'withdrawn') {
        return expense;
      }
    }
    return null;
  }

  private static otherExpense(store: AppStore, tripId: string, selfId: string): Expense | null {
    for (let i = 0; i < store.expenses.length; i++) {
      const expense = store.expenses[i];
      if (expense.tripId === tripId && expense.id !== selfId && expense.status !== 'withdrawn') {
        return expense;
      }
    }
    return null;
  }

  private static canReimburse(trip: Trip): boolean {
    if (trip.status === 'ended') {
      return true;
    }
    return trip.status === 'cancelled' && trip.started;
  }

  private static windowMessage(trip: Trip, status: string, rejectedAt: string): string {
    if (!isDateText(trip.endDate)) {
      return '出差日期不完整';
    }
    const today = todayString();
    if (today <= addDays(trip.endDate, RuleConfig.reimburseDays)) {
      return '';
    }
    if (status === 'rejected' && rejectedAt.length >= 10) {
      const day = rejectedAt.substring(0, 10);
      if (today <= addDays(day, RuleConfig.rejectRetryDays)) {
        return '';
      }
      return '已超过驳回后的重提期限';
    }
    return '已超过报销期限，请联系财务在后台开特例';
  }

  private static involved(store: AppStore, docType: string, docId: string, userId: string): boolean {
    for (let i = 0; i < store.tasks.length; i++) {
      const task = store.tasks[i];
      if (task.docType === docType && task.docId === docId && task.assigneeId === userId) {
        return true;
      }
    }
    return false;
  }

  private static docApplicant(store: AppStore, docType: string, docId: string): string {
    if (docType === 'trip' || docType === 'cancel') {
      const trip = store.findTrip(docId);
      return trip === null ? '' : trip.applicantId;
    }
    if (docType === 'change') {
      const change = store.findChange(docId);
      return change === null ? '' : change.applicantId;
    }
    const expense = store.findExpense(docId);
    return expense === null ? '' : expense.applicantId;
  }

  private static matchVersion(store: AppStore, docType: string, docId: string, version: number): string {
    if (docType === 'trip' || docType === 'cancel') {
      const trip = store.findTrip(docId);
      if (trip === null) {
        return '单据不存在';
      }
      if (trip.version !== version) {
        return '单据已被他人更新，请刷新后再处理';
      }
      return '';
    }
    if (docType === 'change') {
      const change = store.findChange(docId);
      if (change === null) {
        return '单据不存在';
      }
      if (change.version !== version) {
        return '单据已被他人更新，请刷新后再处理';
      }
      return '';
    }
    const expense = store.findExpense(docId);
    if (expense === null) {
      return '单据不存在';
    }
    if (expense.version !== version) {
      return '单据已被他人更新，请刷新后再处理';
    }
    return '';
  }

  private static mergeMeals(trip: Trip, input: MealDay[]): MealDay[] {
    const standard = TravelEngine.buildMeals(trip);
    for (let i = 0; i < standard.length; i++) {
      for (let j = 0; j < input.length; j++) {
        if (input[j].date === standard[i].date) {
          standard[i].kept = input[j].kept;
        }
      }
    }
    return standard;
  }

  private static mealSum(meals: MealDay[]): number {
    let sum = 0;
    for (let i = 0; i < meals.length; i++) {
      if (meals[i].kept) {
        sum += meals[i].amount;
      }
    }
    return cents(sum);
  }

  private static cityOn(segments: Segment[], date: string): string {
    let chosen = segments.length > 0 ? segments[0].toCity : '';
    for (let i = 0; i < segments.length; i++) {
      if (segments[i].date.length > 0 && segments[i].date <= date && segments[i].toCity.length > 0) {
        chosen = segments[i].toCity;
      }
    }
    return chosen;
  }

  private static topMeal(segments: Segment[]): number {
    let best = 0;
    for (let i = 0; i < segments.length; i++) {
      const city = findCity(segments[i].toCity);
      if (city !== null && mealLimit(city.tier) > best) {
        best = mealLimit(city.tier);
      }
    }
    return best;
  }

  private static knownSeat(mode: string, seat: string): boolean {
    const options = seatOptions(mode);
    for (let i = 0; i < options.length; i++) {
      if (options[i] === seat) {
        return true;
      }
    }
    return false;
  }

  private static modeOfSeat(seat: string): string {
    if (seat === '经济舱' || seat === '公务舱') {
      return '飞机';
    }
    if (seat === '二等座' || seat === '一等座' || seat === '商务座') {
      return '高铁/动车';
    }
    if (seat === '硬座' || seat === '硬卧' || seat === '软卧') {
      return '火车';
    }
    return '';
  }

  private static titleOk(buyer: string): boolean {
    const titles = invoiceTitles();
    const got = compactText(buyer);
    for (let i = 0; i < titles.length; i++) {
      if (compactText(titles[i]) === got) {
        return true;
      }
    }
    return false;
  }

  private static digits(text: string, min: number, max: number): boolean {
    if (text.length < min || text.length > max) {
      return false;
    }
    for (let i = 0; i < text.length; i++) {
      const ch = text.charAt(i);
      if (ch < '0' || ch > '9') {
        return false;
      }
    }
    return true;
  }

  private static invoiceOwner(store: AppStore, selfId: string, invoiceNo: string): string {
    for (let i = 0; i < store.expenses.length; i++) {
      const expense = store.expenses[i];
      if (expense.id === selfId || expense.status === 'withdrawn') {
        continue;
      }
      for (let n = 0; n < expense.lines.length; n++) {
        if (expense.lines[n].invoiceNo === invoiceNo) {
          return expense.no.length === 0 ? expense.id : expense.no;
        }
      }
    }
    return '';
  }

  private static hasAnyCity(segments: Segment[]): boolean {
    for (let i = 0; i < segments.length; i++) {
      if (segments[i].fromCity.length > 0 || segments[i].toCity.length > 0) {
        return true;
      }
    }
    return false;
  }

  private static nextNo(store: AppStore, prefix: string): string {
    store.dailySeq = store.dailySeq + 1;
    return `${prefix}${todayString().split('-').join('')}${pad4(store.dailySeq)}`;
  }
}
