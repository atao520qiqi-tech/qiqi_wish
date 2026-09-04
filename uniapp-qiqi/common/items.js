// 心愿商品数据
// 文案：每句都是和这份食物相关的浪漫小日常
// 图片：Unsplash 静态地址（高兼容，@error 兜底显示 emoji）
// hot: 本周心愿榜（带 HOT 红标）
// sold：已许愿次数，从后端 /api/item-stats 接口实时拉取，不在本地写死
function makeItem(id, name, category, priceLabel, emoji, image, hot) {
  const o = { id: id, name: name, category: category, priceLabel: priceLabel, emoji: emoji, image: image };
  // 不再设置 o.sold，由前端请求后端实时获取
  if (hot) o.hot = true;
  return o;
}

// 通用食物 fallback：使用 emoji SVG 占位（永远可用）
// 由各 item 的 image 字段直接指向 Unsplash 固定 ID

const items = [
  // ===== 美食（标 HOT） =====
  makeItem('bbq',       '烧烤拼盘',     '美食', '吃完记得亲一口',       '🍢', 'https://images.unsplash.com/photo-1529193591184-b1d58069ecdd?w=400&q=70', true),
  makeItem('cutlet',    '香酥大鸡排',   '美食', '这一口归你',           '🍗', 'https://images.unsplash.com/photo-1626645738196-c2a7c87a8f58?w=400&q=70'),
  makeItem('hotpot',    '双人小火锅',   '美食', '你涮我捞，刚刚好',     '🍲', 'https://images.unsplash.com/photo-1547592180-85f173990554?w=400&q=70', true),
  makeItem('mala',      '麻辣烫大份',   '美食', '我喂你吃那口最辣的',   '🌶️', 'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=400&q=70'),
  makeItem('lazi',      '麻辣香锅',     '美食', '辣到哈气就亲我一口',   '🥘', 'https://images.unsplash.com/photo-1455619452474-d2be8b1e70cd?w=400&q=70'),
  makeItem('chuaner',   '川式冒菜',     '美食', '麻得嘴唇都在想你',     '🍜', 'https://images.unsplash.com/photo-1582450871972-ab5ca641643d?w=400&q=70'),
  makeItem('kfc',       '炸鸡全家桶',   '美食', '抱着桶一起刷剧',       '🍗', 'https://images.unsplash.com/photo-1562967914-608f82629710?w=400&q=70', true),
  makeItem('pizza',     '芝心披萨',     '美食', '边吃边给我擦嘴角',     '🍕', 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=400&q=70'),
  makeItem('burger',    '牛肉汉堡',     '美食', '你咬一口我咬一口',     '🍔', 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400&q=70'),
  makeItem('rice',      '黄焖鸡米饭',   '美食', '连汤汁都不许剩',       '🍱', 'https://images.unsplash.com/photo-1567337710282-00832b415979?w=400&q=70'),
  makeItem('noodles',   '兰州牛肉面',   '美食', '吸溜吸溜我在旁边',     '🥣', 'https://images.unsplash.com/photo-1552611052-33e04de081de?w=400&q=70'),
  makeItem('wonton',    '鲜肉小馄饨',   '美食', '吹凉一点再喂我',       '🥟', 'https://images.unsplash.com/photo-1496116218417-1a781b1c416c?w=400&q=70'),
  makeItem('ramen',     '深夜拉面',     '美食', '你喝汤我吃面',         '🍜', 'https://images.unsplash.com/photo-1623341214825-9f4f963727da?w=400&q=70'),
  makeItem('sushi',     '三文鱼寿司',   '美食', '你喂我一枚',           '🍣', 'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=400&q=70'),
  makeItem('steak',     '黑椒牛排',     '美食', '切好喂我一口',         '🥩', 'https://images.unsplash.com/photo-1558030006-450675393462?w=400&q=70'),
  makeItem('pasta',     '奶油意面',     '美食', '盘底的酱归你',         '🍝', 'https://images.unsplash.com/photo-1551183053-bf91a1d81141?w=400&q=70'),
  makeItem('salad',     '清爽蔬果碗',   '美食', '吃草也要一起',         '🥗', 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=400&q=70'),

  // ===== 甜品 =====
  makeItem('dessert',     '草莓奶油蛋糕', '甜品', '第一口蛋糕喂给你',     '🍰', 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=400&q=70', true),
  makeItem('tea',         '珍珠奶茶',     '甜品', '吸管留给你那杯',       '🧋', 'https://images.unsplash.com/photo-1558857563-b371033873b8?w=400&q=70', true),
  makeItem('icecream',    '双球冰淇淋',   '甜品', '舔到鼻尖也甜',         '🍦', 'https://images.unsplash.com/photo-1488900128323-21503983a07e?w=400&q=70'),
  makeItem('macaron',     '马卡龙礼盒',   '甜品', '我吃甜你吃我',         '🧁', 'https://images.unsplash.com/photo-1558326567-98ae2405596b?w=400&q=70'),
  makeItem('tiramisu',    '提拉米苏',     '甜品', '可可粉蹭到鼻尖了',     '🍮', 'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?w=400&q=70'),
  makeItem('mochi',       '草莓大福',     '甜品', '你一口我一口',         '🍡', 'https://images.unsplash.com/photo-1606756790138-261d2b21cd75?w=400&q=70'),
  makeItem('cookie',      '手工曲奇',     '甜品', '碎屑我负责舔干净',     '🍪', 'https://images.unsplash.com/photo-1499636136210-6f4ee915583e?w=400&q=70'),
  makeItem('pudding',     '焦糖布丁',     '甜品', '焦糖也归你',           '🥄', 'https://images.unsplash.com/photo-1551024506-0bccd828d307?w=400&q=70'),
  makeItem('milkpudding', '双皮奶',       '甜品', '比你还嫩滑',           '🥛', 'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=400&q=70'),

  // ===== 水果 =====
  makeItem('fruit-box',   '缤纷水果切盒', '水果', '我负责切你负责夸',     '🍓', 'https://images.unsplash.com/photo-1610832958506-aa56368176cf?w=400&q=70'),
  makeItem('mango',       '海南大芒果',   '水果', '帮你把核剔干净',       '🥭', 'https://images.unsplash.com/photo-1553279030-83ba509d846c?w=400&q=70'),
  makeItem('cherry',      '智利车厘子',   '水果', '梗都摘好了直接吃',     '🍒', 'https://images.unsplash.com/photo-1520006403909-838d6b92c22e?w=400&q=70', true),
  makeItem('strawberry',  '丹东草莓',     '水果', '尖尖最甜的那颗给你',   '🍓', 'https://images.unsplash.com/photo-1518635017498-87f514b751ba?w=400&q=70', true),
  makeItem('watermelon',  '麒麟西瓜',     '水果', '中间无籽那一口',       '🍉', 'https://images.unsplash.com/photo-1502741224143-90386d7f8c82?w=400&q=70'),
  makeItem('kiwi',        '佳沛猕猴桃',   '水果', '皮我来削',             '🥝', 'https://images.unsplash.com/photo-1585059895524-72359e06133a?w=400&q=70'),
  makeItem('grape',       '阳光玫瑰葡萄', '水果', '整串都是你的',         '🍇', 'https://images.unsplash.com/photo-1599819811279-d5ad9cccf838?w=400&q=70'),
  makeItem('lemon',       '香水柠檬',     '水果', '泡水也要一起',         '🍋', 'https://images.unsplash.com/photo-1590502593747-42a996133562?w=400&q=70'),
  makeItem('dragon',      '红心火龙果',   '水果', '吃了一口嘴也红了',     '🐉', 'https://images.unsplash.com/photo-1527325678287-58b94d1cb1e3?w=400&q=70'),

  // ===== 小零食 =====
  makeItem('snack-box',     '赵一鸣零食大礼包', '小零食', '拆开就是约会',         '🍿', 'https://images.unsplash.com/photo-1599490659213-e2b9527bd087?w=400&q=70', true),
  makeItem('chips',         '乐事大薯片',       '小零食', '最后一片留给你',       '🥔', 'https://images.unsplash.com/photo-1613919113640-25732ec5e61f?w=400&q=70'),
  makeItem('spicy',         '麻辣王子辣条',     '小零食', '辣到流泪就抱紧',       '🌶️', 'https://images.unsplash.com/photo-1606471191009-63994c53433b?w=400&q=70', true),
  makeItem('weilong',       '卫龙大面筋',       '小零食', '分享童年的甜',         '🌶️', 'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=400&q=70'),
  makeItem('beef-jerk',     '牛肉干大包',       '小零食', '嚼劲满分像你',         '🥩', 'https://images.unsplash.com/photo-1544025162-d76694265947?w=400&q=70'),
  makeItem('squid',         '手撕鱿鱼条',       '小零食', '边吃边讲悄悄话',       '🦑', 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=400&q=70'),
  makeItem('duck-neck',     '绝味鸭脖',         '小零食', '帮你啃干净',           '🦆', 'https://images.unsplash.com/photo-1580654712603-eb43273aff33?w=400&q=70'),
  makeItem('seaweed',       '海苔大片',         '小零食', '咔嚓一声咬下去',       '🌊', 'https://images.unsplash.com/photo-1576855406293-8b1d28b8a8df?w=400&q=70'),
  makeItem('cheese',        '芝士夹心饼干',     '小零食', '咸甜都归你',           '🧀', 'https://images.unsplash.com/photo-1558961363-fa8fdf82db35?w=400&q=70'),
  makeItem('shrimp',        '虾条小浣熊',       '小零食', '捏碎了分你一半',       '🦐', 'https://images.unsplash.com/photo-1625938145744-533e82c2f1df?w=400&q=70'),
  makeItem('chicken-feet',  '泡椒凤爪',         '小零食', '一起吐骨头',           '🐔', 'https://images.unsplash.com/photo-1604501044906-89ce2cf02c5b?w=400&q=70'),
  makeItem('gelly',         '蒟蒻果冻',         '小零食', 'Q弹像你的脸',          '🍮', 'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=400&q=70'),
  makeItem('nuts',          '每日坚果大罐',     '小零食', '罐子归你盖',           '🥜', 'https://images.unsplash.com/photo-1599599810769-bcde5a160d32?w=400&q=70'),
  makeItem('lollipop',      '不二家棒棒糖',     '小零食', '甜到心里',             '🍭', 'https://images.unsplash.com/photo-1582058091505-f87a2e55a40f?w=400&q=70'),
  makeItem('chocolate',     '歌帝梵巧克力',     '小零食', '这口丝滑得像你',       '🍫', 'https://images.unsplash.com/photo-1481391319762-47dff72954d9?w=400&q=70'),

  // ===== 饮料 =====
  makeItem('xicha',       '喜茶满杯橙子',         '饮料', '橙子片贴脸上拍一张',   '🍊', 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=400&q=70'),
  makeItem('bawang',      '霸王茶姬伯牙绝弦',     '饮料', '茉莉香里藏了我的心思', '🍵', 'https://images.unsplash.com/photo-1571805341302-f857806e5b9c?w=400&q=70'),
  makeItem('nai',         '奈雪霸气芝士葡萄',     '饮料', '奶盖蹭到鼻尖好可爱',   '🍇', 'https://images.unsplash.com/photo-1561758033-d89a9ad46330?w=400&q=70'),
  makeItem('chabao',      '茶百道鲜百香',         '饮料', '百香果籽一起吸进去',   '🥤', 'https://images.unsplash.com/photo-1546039907-7fa05f864c02?w=400&q=70'),
  makeItem('luckin',      '瑞幸生椰拿铁',         '饮料', '打工人也需要你的甜',   '☕', 'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=400&q=70', true),
  makeItem('star',        '星冰乐草莓',           '饮料', '尖顶留到最后吃',       '🍓', 'https://images.unsplash.com/photo-1469307670224-ddb937228b4d?w=400&q=70'),
  makeItem('cola',        '可口可乐瓶装',         '饮料', '冰镇的递给你',         '🥤', 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?w=400&q=70'),
  makeItem('sprite',      '雪碧柠檬味',           '饮料', '透心凉心飞扬',         '💚', 'https://images.unsplash.com/photo-1624552184280-9e9631bbeee9?w=400&q=70'),
  makeItem('water',       '农夫山泉',             '饮料', '有点甜你也是',         '💧', 'https://images.unsplash.com/photo-1564419320461-6870880221ad?w=400&q=70'),
  makeItem('suanmei',     '酸梅汤一扎',           '饮料', '酸酸甜甜像你吃醋的样子', '🧊', 'https://images.unsplash.com/photo-1546171753-97d7676e4602?w=400&q=70'),
  makeItem('yogurt',      '活乳酸菌饮料',         '饮料', '肠道通畅心情好',       '🥛', 'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=400&q=70'),
  makeItem('beer',        '1664 白啤',            '饮料', '微醺的时候抱紧我',     '🍺', 'https://images.unsplash.com/photo-1535958636474-b021ee887b13?w=400&q=70'),

  // ===== 陪伴 =====
  makeItem('game',      '陪玩一局游戏',   '陪伴', '输了也不许生气',           '🎮', 'https://images.unsplash.com/photo-1542751371-adc38448a05e?w=400&q=70'),
  makeItem('movie',     '点播电影之夜',   '陪伴', '恐怖镜头要躲我怀里',       '🎬', 'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?w=400&q=70', true),
  makeItem('walk',      '公园漫步',       '陪伴', '手不许松',                 '🌅', 'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=400&q=70'),
  makeItem('cook',      '一起做顿饭',     '陪伴', '你负责尝我负责做',         '🍳', 'https://images.unsplash.com/photo-1556909114-f6e7ad7d3136?w=400&q=70'),
  makeItem('bike',      '夜骑单车',       '陪伴', '下坡的时候抱我腰',         '🚴', 'https://images.unsplash.com/photo-1485965120184-e220f721d03e?w=400&q=70'),
  makeItem('book',      '一起看书发呆',   '陪伴', '你看我也看你',             '📖', 'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=400&q=70'),
  makeItem('shopping',  '陪逛小街',       '陪伴', '帮我拎包是义务',           '🛍️', 'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=400&q=70'),
  makeItem('sleep',     '一起赖床',       '陪伴', '周末自然醒就是幸福',       '🛏️', 'https://images.unsplash.com/photo-1505693416388-ac5ce068fe85?w=400&q=70'),

  // ===== 宠爱 =====
  makeItem('massage',   '十分钟按摩',     '宠爱', '按完你也要亲我一口',       '💆', 'https://images.unsplash.com/photo-1544161515-4ab6ce6db874?w=400&q=70', true),
  makeItem('flowers',   '一束鲜花',       '宠爱', '花配你你配我',             '💐', 'https://images.unsplash.com/photo-1523438885200-e635ba2c371e?w=400&q=70'),
  makeItem('letter',    '一封手写信',     '宠爱', '字丑但心诚',               '💌', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?w=400&q=70'),
  makeItem('song',      '一首专属歌',     '宠爱', '歌词里都是你',             '🎵', 'https://images.unsplash.com/photo-1511379938547-c1f69419868d?w=400&q=70'),
  makeItem('photo',     '一套情侣照',     '宠爱', '每一张都好看',             '📸', 'https://images.unsplash.com/photo-1520854221256-17451cc331bf?w=400&q=70'),
  makeItem('wish',      '一个愿望实现',   '宠爱', '认真许的都会灵',           '✨', 'https://images.unsplash.com/photo-1513151233558-d860c5398176?w=400&q=70'),
  makeItem('warm',      '一句窝心话',     '宠爱', '听到会笑的那种',           '🤍', 'https://images.unsplash.com/photo-1518895949257-7621c3c786d7?w=400&q=70')
];

export default items;
