import { ActionLog, AppMessage, ApprovalTask, BankAccount, ChangeDoc, DemoAccount, Expense, ExpenseLine, MealDay,
  Segment, Trip, User } from '../model/Types';
import { RoleCode } from './Rules';
import { addDays, nowText, todayString } from '../domain/Format';

export class SeedPack {
  users: User[] = [];
  banks: BankAccount[] = [];
  trips: Trip[] = [];
  changes: ChangeDoc[] = [];
  expenses: Expense[] = [];
  tasks: ApprovalTask[] = [];
  logs: ActionLog[] = [];
  messages: AppMessage[] = [];
}

export function createSeed(): SeedPack {
  const pack = new SeedPack();
  const today = todayString();
  const stamp = nowText();
  pack.users = buildUsers();
  pack.banks = buildBanks();
  pack.trips = buildTrips(today, stamp);
  pack.tasks = buildTasks(stamp);
  pack.expenses = buildExpenses(today, stamp);
  pack.messages = buildMessages(stamp);
  pack.logs = buildLogs(stamp);
  return pack;
}

export function demoAccounts(): DemoAccount[] {
  return [
    demo('员工', '张三', 'E1001', '13800001001', 'Emp@123456', '研发部', '普通员工，主管是李四'),
    demo('直属主管', '李四', 'E1002', '13800001002', 'Mgr@123456', '研发部', '审批张三的出差和报销'),
    demo('部门负责人', '王五', 'E1003', '13800001003', 'Head@123456', '研发部', '跨省、超标、高金额加签'),
    demo('分管领导', '赵衡', 'E1004', '13800001004', 'Dir@123456', '总经办', '预计费用超过 1 万元时审批'),
    demo('财务审核', '陈静', 'E1005', '13800001005', 'Fin@123456', '财务部', '核验发票，只能核减'),
    demo('财务出纳', '孙倩', 'E1006', '13800001006', 'Pay@123456', '财务部', '确认打款并填写流水号'),
    demo('系统管理员', '周敏', 'E1007', '13800001007', 'Admin@123456', '信息技术部', '查看全部单据，不能改差标'),
    demo('已停用', '吴九', 'E1008', '13800001008', 'Stop@123456', '研发部', '离职账号，登录会被拒绝')
  ];
}

function demo(roleName: string, name: string, staffNo: string, phone: string, password: string, department: string,
  note: string): DemoAccount {
  const item = new DemoAccount();
  item.roleName = roleName;
  item.name = name;
  item.staffNo = staffNo;
  item.phone = phone;
  item.password = password;
  item.department = department;
  item.note = note;
  return item;
}

function buildUsers(): User[] {
  const list: User[] = [];
  list.push(makeUser('u_zhangsan', 'E1001', '13800001001', '张三', 'Emp@123456', '研发部', '软件工程师', '员工',
    'u_lisi', 'u_wangwu', [RoleCode.employee], true));
  list.push(makeUser('u_lisi', 'E1002', '13800001002', '李四', 'Mgr@123456', '研发部', '研发主管', '主管',
    'u_wangwu', 'u_wangwu', [RoleCode.employee, RoleCode.manager], true));
  list.push(makeUser('u_wangwu', 'E1003', '13800001003', '王五', 'Head@123456', '研发部', '部门负责人', '经理',
    'u_zhaoheng', 'u_zhaoheng', [RoleCode.employee, RoleCode.deptHead], true));
  list.push(makeUser('u_zhaoheng', 'E1004', '13800001004', '赵衡', 'Dir@123456', '总经办', '分管领导', '总监',
    '', '', [RoleCode.employee, RoleCode.executive], true));
  list.push(makeUser('u_chenjing', 'E1005', '13800001005', '陈静', 'Fin@123456', '财务部', '财务审核', '主管',
    'u_zhaoheng', 'u_zhaoheng', [RoleCode.employee, RoleCode.finance], true));
  list.push(makeUser('u_sunqian', 'E1006', '13800001006', '孙倩', 'Pay@123456', '财务部', '出纳', '员工',
    'u_chenjing', 'u_zhaoheng', [RoleCode.employee, RoleCode.cashier], true));
  list.push(makeUser('u_zhoumin', 'E1007', '13800001007', '周敏', 'Admin@123456', '信息技术部', '系统管理员', '经理',
    'u_zhaoheng', 'u_zhaoheng', [RoleCode.employee, RoleCode.admin], true));
  list.push(makeUser('u_wujiu', 'E1008', '13800001008', '吴九', 'Stop@123456', '研发部', '软件工程师', '员工',
    'u_lisi', 'u_wangwu', [RoleCode.employee], false));
  return list;
}

function makeUser(id: string, staffNo: string, phone: string, name: string, password: string, department: string,
  job: string, level: string, managerId: string, deptHeadId: string, roles: string[], active: boolean): User {
  const user = new User();
  user.id = id;
  user.staffNo = staffNo;
  user.phone = phone;
  user.name = name;
  user.password = password;
  user.department = department;
  user.job = job;
  user.level = level;
  user.city = '北京';
  user.province = '北京';
  user.managerId = managerId;
  user.deptHeadId = deptHeadId;
  user.executiveId = 'u_zhaoheng';
  user.roles = roles;
  user.active = active;
  return user;
}

function buildBanks(): BankAccount[] {
  return [
    bank('b1', 'u_zhangsan', '张三', '工商银行', '北京中关村支行', '1234', true),
    bank('b2', 'u_lisi', '李四', '建设银行', '北京上地支行', '5678', true),
    bank('b3', 'u_wangwu', '王五', '中国银行', '北京学院路支行', '2468', true),
    bank('b4', 'u_zhaoheng', '赵衡', '招商银行', '北京金融街支行', '1357', true),
    bank('b5', 'u_chenjing', '陈静', '工商银行', '北京复兴门支行', '1111', true),
    bank('b6', 'u_sunqian', '孙倩', '建设银行', '北京西单支行', '2222', true),
    bank('b7', 'u_zhoumin', '周敏', '农业银行', '北京望京支行', '3333', true)
  ];
}

function bank(id: string, userId: string, accountName: string, bankName: string, branch: string, tail: string,
  isDefault: boolean): BankAccount {
  const item = new BankAccount();
  item.id = id;
  item.userId = userId;
  item.accountName = accountName;
  item.bank = bankName;
  item.branch = branch;
  item.tail = tail;
  item.isDefault = isDefault;
  item.enabled = true;
  return item;
}

function buildTrips(today: string, stamp: string): Trip[] {
  const day = today.split('-').join('');
  const list: Trip[] = [];
  const t1 = trip('trip_01', `TR${day}0001`, 'u_zhangsan', '前往天津拜访华北客户，确认二期需求', addDays(today, 8),
    addDays(today, 9), 'pending', stamp);
  t1.segments = [seg('北京', '天津', t1.startDate, '高铁/动车', '二等座', 1)];
  t1.transport = 400;
  t1.hotel = 300;
  t1.total = 700;
  t1.mealEstimate = 160;
  list.push(t1);

  const t2 = trip('trip_02', `TR${day}0002`, 'u_zhangsan', '前往上海拜访星河客户，演示差旅方案', addDays(today, 10),
    addDays(today, 12), 'pending', stamp);
  t2.segments = [seg('北京', '上海', t2.startDate, '高铁/动车', '二等座', 2)];
  t2.transport = 1100;
  t2.hotel = 900;
  t2.localFee = 100;
  t2.total = 2100;
  t2.mealEstimate = 300;
  list.push(t2);

  const t3 = trip('trip_03', `TR${day}0003`, 'u_zhangsan', '参加上海客户年会并完成合同澄清', addDays(today, 14),
    addDays(today, 16), 'pending', stamp);
  t3.segments = [seg('北京', '上海', t3.startDate, '飞机', '经济舱', 2)];
  t3.transport = 10000;
  t3.hotel = 1500;
  t3.localFee = 500;
  t3.total = 12000;
  t3.mealEstimate = 300;
  t3.overStandard = true;
  t3.overReason = '客户年会指定行程，住宿与交通需要一并结算';
  t3.overItems = ['住宿预计 1500 元，标准上限 900 元'];
  list.push(t3);

  const t4 = trip('trip_04', `TR${day}0004`, 'u_zhangsan', '前往杭州做项目验收', addDays(today, 6),
    addDays(today, 7), 'wait_go', stamp);
  t4.segments = [seg('北京', '杭州', t4.startDate, '高铁/动车', '二等座', 1)];
  t4.transport = 1000;
  t4.hotel = 380;
  t4.localFee = 80;
  t4.total = 1460;
  t4.mealEstimate = 160;
  list.push(t4);

  const t5 = trip('trip_05', `TR${day}0005`, 'u_zhangsan', '在成都支持版本上线', addDays(today, -1),
    addDays(today, 1), 'traveling', stamp);
  t5.segments = [seg('北京', '成都', t5.startDate, '高铁/动车', '二等座', 2)];
  t5.transport = 900;
  t5.hotel = 700;
  t5.localFee = 80;
  t5.total = 1680;
  t5.mealEstimate = 240;
  t5.started = true;
  t5.startNotified = true;
  list.push(t5);

  const t6 = trip('trip_06', `TR${day}0006`, 'u_zhangsan', '上海客户现场联调，已经结束待报销', addDays(today, -11),
    addDays(today, -9), 'ended', stamp);
  t6.segments = [seg('北京', '上海', t6.startDate, '高铁/动车', '二等座', 2)];
  t6.transport = 1100;
  t6.hotel = 900;
  t6.localFee = 100;
  t6.total = 2100;
  t6.mealEstimate = 300;
  t6.started = true;
  t6.startNotified = true;
  t6.endNotified = true;
  list.push(t6);

  const t7 = trip('trip_07', `TR${day}0007`, 'u_zhangsan', '出差', addDays(today, 3), addDays(today, 4), 'rejected',
    stamp);
  t7.segments = [seg('北京', '上海', t7.startDate, '高铁/动车', '二等座', 1)];
  t7.transport = 400;
  t7.hotel = 400;
  t7.total = 800;
  t7.mealEstimate = 200;
  t7.rejectedAt = stamp;
  list.push(t7);

  const t14 = trip('trip_14', `TR${day}0014`, 'u_zhangsan', '深圳紧急客户会议，航班只剩公务舱', addDays(today, 4),
    addDays(today, 5), 'pending', stamp);
  t14.segments = [seg('北京', '深圳', t14.startDate, '飞机', '公务舱', 1)];
  t14.transport = 4200;
  t14.hotel = 400;
  t14.total = 4600;
  t14.mealEstimate = 200;
  t14.overStandard = true;
  t14.overReason = '客户指定航班仅剩公务舱余票';
  t14.overItems = ['交通席别公务舱高于员工可乘经济舱'];
  list.push(t14);

  const t8 = ended('trip_08', `TR${day}0008`, addDays(today, -20), addDays(today, -18), '武汉', '高铁/动车', '二等座',
    2, 900, 700, 60, 2000, 240, stamp);
  list.push(t8);
  const t9 = ended('trip_09', `TR${day}0009`, addDays(today, -27), addDays(today, -25), '南京', '高铁/动车', '二等座',
    2, 900, 760, 80, 2500, 240, stamp);
  list.push(t9);
  const t10 = ended('trip_10', `TR${day}0010`, addDays(today, -32), addDays(today, -30), '广州', '飞机', '经济舱',
    2, 1200, 1000, 80, 3000, 300, stamp);
  list.push(t10);
  const t11 = ended('trip_11', `TR${day}0011`, addDays(today, -45), addDays(today, -44), '苏州', '高铁/动车', '二等座',
    1, 400, 380, 40, 820, 160, stamp);
  t11.status = 'settled';
  t11.remind7 = true;
  t11.remind20 = true;
  t11.deadlineNotified = true;
  list.push(t11);

  const t12 = trip('trip_12', `TR${day}0012`, 'u_lisi', '前往西安参加部门技术评审', addDays(today, 9),
    addDays(today, 10), 'pending', stamp);
  t12.segments = [seg('北京', '西安', t12.startDate, '高铁/动车', '二等座', 1)];
  t12.transport = 800;
  t12.hotel = 380;
  t12.total = 1180;
  t12.mealEstimate = 160;
  list.push(t12);

  const t13 = trip('trip_13', `TR${day}0013`, 'u_zhangsan', '拜访上海客户草稿', addDays(today, 20), '', 'draft', stamp);
  t13.segments = [seg('北京', '上海', t13.startDate, '高铁/动车', '二等座', 0)];
  t13.endDate = '';
  list.push(t13);
  return list;
}

function ended(id: string, no: string, start: string, end: string, toCity: string, mode: string, seat: string,
  nights: number, transport: number, hotel: number, localFee: number, total: number, meal: number,
  stamp: string): Trip {
  const item = trip(id, no, 'u_zhangsan', `前往${toCity}完成已结束的客户拜访`, start, end, 'ended', stamp);
  item.segments = [seg('北京', toCity, start, mode, seat, nights)];
  item.transport = transport;
  item.hotel = hotel;
  item.localFee = localFee;
  item.total = total;
  item.mealEstimate = meal;
  item.started = true;
  item.startNotified = true;
  item.endNotified = true;
  item.remind7 = true;
  item.remind20 = true;
  return item;
}

function trip(id: string, no: string, applicantId: string, reason: string, start: string, end: string, status: string,
  stamp: string): Trip {
  const item = new Trip();
  item.id = id;
  item.no = no;
  item.applicantId = applicantId;
  item.reason = reason;
  item.startDate = start;
  item.endDate = end;
  item.status = status;
  item.version = 1;
  item.createdAt = stamp;
  item.updatedAt = stamp;
  return item;
}

function seg(fromCity: string, toCity: string, date: string, mode: string, seat: string, nights: number): Segment {
  const item = new Segment();
  item.fromCity = fromCity;
  item.toCity = toCity;
  item.date = date;
  item.mode = mode;
  item.seat = seat;
  item.stayNights = nights;
  return item;
}

function buildTasks(stamp: string): ApprovalTask[] {
  const list: ApprovalTask[] = [];
  list.push(task('task_01', 'trip', 'trip_01', 1, '直属主管', 'u_lisi', 'pending', '', stamp));
  list.push(task('task_02', 'trip', 'trip_01', 2, '部门负责人', 'u_wangwu', 'waiting', '', stamp));
  list.push(task('task_03', 'trip', 'trip_02', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_04', 'trip', 'trip_02', 2, '部门负责人', 'u_wangwu', 'pending', '', stamp));
  list.push(task('task_05', 'trip', 'trip_03', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_06', 'trip', 'trip_03', 2, '部门负责人', 'u_wangwu', 'approved', '超标原因已阅读', stamp));
  list.push(task('task_07', 'trip', 'trip_03', 3, '分管领导', 'u_zhaoheng', 'pending', '', stamp));
  list.push(task('task_08', 'trip', 'trip_04', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_09', 'trip', 'trip_04', 2, '部门负责人', 'u_wangwu', 'approved', '同意', stamp));
  list.push(task('task_10', 'trip', 'trip_05', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_11', 'trip', 'trip_05', 2, '部门负责人', 'u_wangwu', 'approved', '同意', stamp));
  list.push(task('task_12', 'trip', 'trip_06', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_13', 'trip', 'trip_06', 2, '部门负责人', 'u_wangwu', 'approved', '同意', stamp));
  list.push(task('task_14', 'trip', 'trip_07', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_15', 'trip', 'trip_07', 2, '部门负责人', 'u_wangwu', 'rejected', '事由未写客户名称', stamp));
  list.push(task('task_16', 'trip', 'trip_14', 1, '直属主管', 'u_lisi', 'pending', '', stamp));
  list.push(task('task_17', 'trip', 'trip_14', 2, '部门负责人', 'u_wangwu', 'waiting', '', stamp));
  list.push(task('task_18', 'trip', 'trip_08', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_19', 'trip', 'trip_08', 2, '部门负责人', 'u_wangwu', 'approved', '同意', stamp));
  list.push(task('task_20', 'trip', 'trip_09', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_21', 'trip', 'trip_09', 2, '部门负责人', 'u_wangwu', 'approved', '同意', stamp));
  list.push(task('task_22', 'trip', 'trip_10', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_23', 'trip', 'trip_10', 2, '部门负责人', 'u_wangwu', 'approved', '同意', stamp));
  list.push(task('task_24', 'trip', 'trip_11', 1, '直属主管', 'u_lisi', 'approved', '同意', stamp));
  list.push(task('task_25', 'trip', 'trip_11', 2, '部门负责人', 'u_wangwu', 'approved', '同意', stamp));
  list.push(task('task_26', 'trip', 'trip_12', 1, '直属主管', 'u_wangwu', 'pending', '', stamp));
  list.push(task('task_e1', 'expense', 'exp_01', 1, '直属主管', 'u_lisi', 'pending', '', stamp));
  list.push(task('task_e2', 'expense', 'exp_01', 2, '财务审核', 'u_chenjing', 'waiting', '', stamp));
  list.push(task('task_e3', 'expense', 'exp_02', 1, '直属主管', 'u_lisi', 'approved', '行程属实', stamp));
  list.push(task('task_e4', 'expense', 'exp_02', 2, '财务审核', 'u_chenjing', 'pending', '', stamp));
  list.push(task('task_e5', 'expense', 'exp_03', 1, '直属主管', 'u_lisi', 'approved', '行程属实', stamp));
  list.push(task('task_e6', 'expense', 'exp_03', 2, '部门负责人', 'u_wangwu', 'approved', '超标已说明', stamp));
  list.push(task('task_e7', 'expense', 'exp_03', 3, '财务审核', 'u_chenjing', 'approved', '住宿已按标准核减', stamp));
  list.push(task('task_e8', 'expense', 'exp_04', 1, '直属主管', 'u_lisi', 'approved', '行程属实', stamp));
  list.push(task('task_e9', 'expense', 'exp_04', 2, '财务审核', 'u_chenjing', 'approved', '票据齐全', stamp));
  return list;
}

function task(id: string, docType: string, docId: string, order: number, nodeName: string, assigneeId: string,
  status: string, comment: string, stamp: string): ApprovalTask {
  const item = new ApprovalTask();
  item.id = id;
  item.docType = docType;
  item.docId = docId;
  item.order = order;
  item.nodeName = nodeName;
  item.assigneeId = assigneeId;
  item.status = status;
  item.comment = comment;
  if (status === 'approved' || status === 'rejected') {
    item.actedAt = stamp;
  }
  return item;
}

function buildExpenses(today: string, stamp: string): Expense[] {
  const day = today.split('-').join('');
  const list: Expense[] = [];
  const e1 = expense('exp_01', `EX${day}0001`, 'trip_08', 'pending', 1800, 1800, 240, stamp);
  e1.lines = [
    line('l1', '交通', addDays(today, -20), '武汉', '二等座', 0, 800, 800, false, '', '', '044002600001', addDays(today, -20)),
    line('l2', '住宿', addDays(today, -20), '武汉', '', 2, 700, 700, false, '', '', '044002600002', addDays(today, -19)),
    line('l3', '市内交通', addDays(today, -20), '武汉', '', 0, 60, 60, false, '', '', '044002600003', addDays(today, -20))
  ];
  e1.meals = meals(addDays(today, -20), 3, '武汉', 80);
  list.push(e1);

  const e2 = expense('exp_02', `EX${day}0002`, 'trip_09', 'finance', 1980, 1980, 240, stamp);
  e2.lines = [
    line('l4', '交通', addDays(today, -27), '南京', '二等座', 0, 900, 900, false, '', '', '044002600004', addDays(today, -27)),
    line('l5', '住宿', addDays(today, -27), '南京', '', 2, 760, 760, false, '', '', '044002600005', addDays(today, -26)),
    line('l6', '市内交通', addDays(today, -27), '南京', '', 0, 80, 80, false, '', '', '044002600006', addDays(today, -27))
  ];
  e2.meals = meals(addDays(today, -27), 3, '南京', 80);
  list.push(e2);

  const e3 = expense('exp_03', `EX${day}0003`, 'trip_10', 'pay', 2380, 2280, 300, stamp);
  e3.invoiceChecked = true;
  e3.lines = [
    line('l7', '交通', addDays(today, -32), '广州', '经济舱', 0, 1000, 1000, false, '', '', '044002600007', addDays(today, -40)),
    line('l8', '住宿', addDays(today, -32), '广州', '', 2, 1000, 900, true, '客户指定酒店，房价高于差标', '按一线员工上限两晚',
      '044002600008', addDays(today, -32)),
    line('l9', '市内交通', addDays(today, -32), '广州', '', 0, 80, 80, false, '', '', '044002600009', addDays(today, -32))
  ];
  e3.meals = meals(addDays(today, -32), 3, '广州', 100);
  list.push(e3);

  const e4 = expense('exp_04', `EX${day}0004`, 'trip_11', 'paid', 980, 980, 160, stamp);
  e4.invoiceChecked = true;
  e4.payDate = addDays(today, -2);
  e4.paySerial = 'BANK202612020018';
  e4.lines = [
    line('l10', '交通', addDays(today, -45), '苏州', '二等座', 0, 400, 400, false, '', '', '044002600010', addDays(today, -45)),
    line('l11', '住宿', addDays(today, -45), '苏州', '', 1, 380, 380, false, '', '', '044002600011', addDays(today, -45)),
    line('l12', '市内交通', addDays(today, -45), '苏州', '', 0, 40, 40, false, '', '', '044002600012', addDays(today, -45))
  ];
  e4.meals = meals(addDays(today, -45), 2, '苏州', 80);
  list.push(e4);
  return list;
}

function expense(id: string, no: string, tripId: string, status: string, declareTotal: number, approvedTotal: number,
  mealAmount: number, stamp: string): Expense {
  const item = new Expense();
  item.id = id;
  item.no = no;
  item.applicantId = 'u_zhangsan';
  item.tripId = tripId;
  item.status = status;
  item.version = 1;
  item.declareTotal = declareTotal;
  item.approvedTotal = approvedTotal;
  item.mealAmount = mealAmount;
  item.bankId = 'b1';
  item.bankName = '工商银行';
  item.bankTail = '1234';
  item.accountName = '张三';
  item.note = '按实际票据报销';
  item.createdAt = stamp;
  item.updatedAt = stamp;
  return item;
}

function line(id: string, kind: string, date: string, cityName: string, seat: string, nights: number, amount: number,
  approved: number, over: boolean, overReason: string, cutReason: string, invoiceNo: string, invoiceDate: string): ExpenseLine {
  const item = new ExpenseLine();
  item.id = id;
  item.kind = kind;
  item.date = date;
  item.city = cityName;
  item.seat = seat;
  item.nights = nights;
  item.amount = amount;
  item.approved = approved;
  item.over = over;
  item.overReason = overReason;
  item.cutReason = cutReason;
  item.invoiceNo = invoiceNo;
  item.invoiceDate = invoiceDate;
  item.buyer = 'Demo科技有限公司';
  item.seller = '示例商户';
  item.fileName = '演示影像.jpg';
  return item;
}

function meals(start: string, count: number, cityName: string, amount: number): MealDay[] {
  const list: MealDay[] = [];
  for (let i = 0; i < count; i++) {
    const item = new MealDay();
    item.date = addDays(start, i);
    item.city = cityName;
    item.amount = amount;
    item.kept = true;
    list.push(item);
  }
  return list;
}

function buildMessages(stamp: string): AppMessage[] {
  return [
    message('m1', 'u_zhangsan', '你的出差申请已被驳回', '王五驳回了事由为「出差」的申请', 'trip', 'trip_07', false, stamp, '审批'),
    message('m2', 'u_lisi', '张三的出差申请待你审批', '天津与深圳两张申请，以及一张报销单', 'trip', 'trip_01', false, stamp, '审批'),
    message('m3', 'u_wangwu', '有单据待你审批', '张三的上海出差和李四的西安出差', 'trip', 'trip_02', false, stamp, '审批'),
    message('m4', 'u_zhaoheng', '有高金额出差待你审批', '张三的上海年会申请预计 12000 元', 'trip', 'trip_03', false, stamp, '审批'),
    message('m5', 'u_chenjing', '张三的报销单待审核', '南京出差报销待财务核验', 'expense', 'exp_02', false, stamp, '报销'),
    message('m6', 'u_sunqian', '张三的报销单待打款', '广州出差已审核，等待确认打款', 'expense', 'exp_03', false, stamp, '报销')
  ];
}

function message(id: string, userId: string, title: string, body: string, docType: string, docId: string, read: boolean,
  stamp: string, category: string): AppMessage {
  const item = new AppMessage();
  item.id = id;
  item.userId = userId;
  item.title = title;
  item.body = body;
  item.docType = docType;
  item.docId = docId;
  item.read = read;
  item.time = stamp;
  item.category = category;
  return item;
}

function buildLogs(stamp: string): ActionLog[] {
  const list: ActionLog[] = [];
  list.push(log('log1', 'trip', 'trip_07', 'u_wangwu', '驳回', '事由未写客户名称', stamp));
  list.push(log('log2', 'expense', 'exp_03', 'u_chenjing', '核减', '住宿按一线员工上限两晚核减为 900 元', stamp));
  list.push(log('log3', 'expense', 'exp_04', 'u_sunqian', '打款', '流水号 BANK202612020018', stamp));
  return list;
}

function log(id: string, docType: string, docId: string, userId: string, action: string, comment: string,
  stamp: string): ActionLog {
  const item = new ActionLog();
  item.id = id;
  item.docType = docType;
  item.docId = docId;
  item.userId = userId;
  item.action = action;
  item.comment = comment;
  item.time = stamp;
  return item;
}
