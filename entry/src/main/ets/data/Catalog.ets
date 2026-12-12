import { CityInfo } from '../model/Types';
import { User } from '../model/Types';
import { RoleCode } from './Rules';

export function allCities(): CityInfo[] {
  return [
    city('北京', '北京', '一线'),
    city('上海', '上海', '一线'),
    city('广州', '广东', '一线'),
    city('深圳', '广东', '一线'),
    city('杭州', '浙江', '新一线'),
    city('成都', '四川', '新一线'),
    city('武汉', '湖北', '新一线'),
    city('南京', '江苏', '新一线'),
    city('苏州', '江苏', '新一线'),
    city('西安', '陕西', '新一线'),
    city('重庆', '重庆', '新一线'),
    city('天津', '天津', '新一线'),
    city('长沙', '湖南', '其他'),
    city('青岛', '山东', '其他'),
    city('厦门', '福建', '其他'),
    city('合肥', '安徽', '其他'),
    city('大连', '辽宁', '其他'),
    city('昆明', '云南', '其他')
  ];
}

function city(name: string, province: string, tier: string): CityInfo {
  const item = new CityInfo();
  item.name = name;
  item.province = province;
  item.tier = tier;
  return item;
}

export function findCity(name: string): CityInfo | null {
  const list = allCities();
  for (let i = 0; i < list.length; i++) {
    if (list[i].name === name) {
      return list[i];
    }
  }
  return null;
}

export function searchCities(keyword: string): CityInfo[] {
  const key = keyword.trim().toLowerCase();
  const list = allCities();
  if (key.length === 0) {
    return list;
  }
  const hit: CityInfo[] = [];
  for (let i = 0; i < list.length; i++) {
    if (list[i].name.indexOf(keyword.trim()) >= 0) {
      hit.push(list[i]);
    }
  }
  return hit;
}

export function invoiceTitles(): string[] {
  return ['Demo科技有限公司', 'Demo科技（北京）有限公司'];
}

export function bankNames(): string[] {
  return ['工商银行', '建设银行', '农业银行', '中国银行', '招商银行', '交通银行'];
}

export function transportModes(): string[] {
  return ['飞机', '高铁/动车', '火车', '长途汽车', '自驾', '其他'];
}

export function seatOptions(mode: string): string[] {
  if (mode === '飞机') {
    return ['经济舱', '公务舱'];
  }
  if (mode === '高铁/动车') {
    return ['二等座', '一等座', '商务座'];
  }
  if (mode === '火车') {
    return ['硬座', '硬卧', '软卧'];
  }
  return [];
}

export function hotelLimit(level: string, tier: string): number {
  if (level === '高管') {
    if (tier === '一线') {
      return 1500;
    }
    if (tier === '新一线') {
      return 1200;
    }
    return 1000;
  }
  if (level === '总监') {
    if (tier === '一线') {
      return 900;
    }
    if (tier === '新一线') {
      return 800;
    }
    return 650;
  }
  if (level === '经理') {
    if (tier === '一线') {
      return 700;
    }
    if (tier === '新一线') {
      return 600;
    }
    return 500;
  }
  if (level === '主管') {
    if (tier === '一线') {
      return 550;
    }
    if (tier === '新一线') {
      return 450;
    }
    return 380;
  }
  if (tier === '一线') {
    return 450;
  }
  if (tier === '新一线') {
    return 380;
  }
  return 300;
}

export function mealLimit(tier: string): number {
  if (tier === '一线') {
    return 100;
  }
  return 80;
}

export function localLimit(tier: string): number {
  if (tier === '一线') {
    return 100;
  }
  return 80;
}

export function maxSeat(level: string, mode: string): string {
  if (mode === '飞机') {
    if (level === '高管') {
      return '公务舱';
    }
    return '经济舱';
  }
  if (mode === '高铁/动车') {
    if (level === '高管' || level === '总监') {
      return '商务座';
    }
    if (level === '经理') {
      return '一等座';
    }
    return '二等座';
  }
  if (mode === '火车') {
    if (level === '员工' || level === '主管') {
      return '硬卧';
    }
    return '软卧';
  }
  return '';
}

function seatRank(mode: string, seat: string): number {
  if (mode === '飞机') {
    if (seat === '公务舱') {
      return 2;
    }
    return 1;
  }
  if (mode === '高铁/动车') {
    if (seat === '商务座') {
      return 3;
    }
    if (seat === '一等座') {
      return 2;
    }
    return 1;
  }
  if (mode === '火车') {
    if (seat === '软卧') {
      return 3;
    }
    if (seat === '硬卧') {
      return 2;
    }
    return 1;
  }
  return 0;
}

export function seatTooHigh(level: string, mode: string, seat: string): boolean {
  const cap = maxSeat(level, mode);
  if (cap.length === 0) {
    return false;
  }
  return seatRank(mode, seat) > seatRank(mode, cap);
}

export function needsSeat(mode: string): boolean {
  return mode === '飞机' || mode === '高铁/动车' || mode === '火车';
}

export function hasRole(user: User, role: string): boolean {
  for (let i = 0; i < user.roles.length; i++) {
    if (user.roles[i] === role) {
      return true;
    }
  }
  return false;
}

export function roleTitle(role: string): string {
  if (role === RoleCode.manager) {
    return '直属主管';
  }
  if (role === RoleCode.deptHead) {
    return '部门负责人';
  }
  if (role === RoleCode.executive) {
    return '分管领导';
  }
  if (role === RoleCode.finance) {
    return '财务审核';
  }
  if (role === RoleCode.cashier) {
    return '财务出纳';
  }
  if (role === RoleCode.admin) {
    return '系统管理员';
  }
  return '员工';
}

export function permissionLines(user: User): string[] {
  const lines: string[] = [];
  lines.push('提交、修改、撤回自己的出差申请和报销单');
  lines.push('查看自己的单据、差旅标准和收款账户');
  if (hasRole(user, RoleCode.manager) || hasRole(user, RoleCode.deptHead) || hasRole(user, RoleCode.executive)) {
    lines.push('审批轮到自己的出差、变更、取消和报销');
    lines.push('可以同意、驳回或转交当前节点，转交每节点一次');
  }
  if (hasRole(user, RoleCode.finance)) {
    lines.push('审核到达财务节点的报销，只能核减金额，不能改大');
  }
  if (hasRole(user, RoleCode.cashier)) {
    lines.push('对待打款报销确认付款并登记流水号，不能给自己的单据打款');
  }
  if (hasRole(user, RoleCode.admin)) {
    lines.push('查看全部单据和意见反馈，不能在手机上修改差标或审批矩阵');
  }
  return lines;
}

export function canOpenApproval(user: User): boolean {
  return hasRole(user, RoleCode.manager) || hasRole(user, RoleCode.deptHead) ||
    hasRole(user, RoleCode.executive) || hasRole(user, RoleCode.finance) || hasRole(user, RoleCode.cashier);
}

export function tripStatusLabel(status: string): string {
  if (status === 'draft') {
    return '草稿';
  }
  if (status === 'pending') {
    return '审批中';
  }
  if (status === 'rejected') {
    return '已驳回';
  }
  if (status === 'withdrawn') {
    return '已撤回';
  }
  if (status === 'wait_go') {
    return '待出行';
  }
  if (status === 'traveling') {
    return '出差中';
  }
  if (status === 'changing') {
    return '变更审批中';
  }
  if (status === 'ended') {
    return '已结束';
  }
  if (status === 'cancelled') {
    return '已取消';
  }
  if (status === 'settled') {
    return '已结清';
  }
  return status;
}

export function expenseStatusLabel(status: string, rejectRole: string): string {
  if (status === 'draft') {
    return '草稿';
  }
  if (status === 'pending') {
    return '审批中';
  }
  if (status === 'finance') {
    return '财务审核中';
  }
  if (status === 'rejected' && rejectRole === 'finance') {
    return '财务驳回';
  }
  if (status === 'rejected') {
    return '已驳回';
  }
  if (status === 'withdrawn') {
    return '已撤回';
  }
  if (status === 'pay') {
    return '待打款';
  }
  if (status === 'paid') {
    return '已打款';
  }
  return status;
}

export function statusTone(status: string): string {
  if (status === 'rejected') {
    return 'warn';
  }
  if (status === 'pending' || status === 'finance' || status === 'changing' || status === 'pay') {
    return 'info';
  }
  if (status === 'wait_go' || status === 'traveling' || status === 'ended') {
    return 'ok';
  }
  if (status === 'paid' || status === 'settled') {
    return 'ok';
  }
  return 'mute';
}
