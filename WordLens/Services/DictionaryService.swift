import Foundation

struct WordDefinition {
    let chinese: String
    let pronunciation: String
    let lemma: String
    let category: String
    let level: String
    let synonyms: [String]
    let isKnown: Bool

    init(chinese: String, pronunciation: String, lemma: String? = nil,
         category: String = "general", level: String = "common",
         synonyms: [String] = [], isKnown: Bool = true) {
        self.chinese = chinese
        self.pronunciation = pronunciation
        self.lemma = lemma ?? ""
        self.category = category
        self.level = level
        self.synonyms = synonyms
        self.isKnown = isKnown
    }
}

enum DictionaryService {
    /// The bundled index is intentionally small and high-frequency. Model
    /// supplied definitions keep less common learning words usable offline;
    /// this index provides stable wording, aliases, and word-form matching.
    private static let common: [String: WordDefinition] = [
        // Fruits & Food
        "apple": .init(chinese: "苹果", pronunciation: "/ˈæpəl/"),
        "banana": .init(chinese: "香蕉", pronunciation: "/bəˈnænə/"),
        "orange": .init(chinese: "橙子", pronunciation: "/ˈɔːrɪndʒ/"),
        "grape": .init(chinese: "葡萄", pronunciation: "/ɡreɪp/"),
        "strawberry": .init(chinese: "草莓", pronunciation: "/ˈstrɔːbəri/"),
        "watermelon": .init(chinese: "西瓜", pronunciation: "/ˈwɔːtərmelən/"),
        "pineapple": .init(chinese: "菠萝", pronunciation: "/ˈpaɪnæpəl/"),
        "mango": .init(chinese: "芒果", pronunciation: "/ˈmæŋɡoʊ/"),
        "lemon": .init(chinese: "柠檬", pronunciation: "/ˈlemən/"),
        "peach": .init(chinese: "桃子", pronunciation: "/piːtʃ/"),
        "pear": .init(chinese: "梨", pronunciation: "/per/"),
        "cherry": .init(chinese: "樱桃", pronunciation: "/ˈtʃeri/"),
        "kiwi": .init(chinese: "猕猴桃", pronunciation: "/ˈkiːwiː/"),
        "avocado": .init(chinese: "牛油果", pronunciation: "/ˌævəˈkɑːdoʊ/"),
        "blueberry": .init(chinese: "蓝莓", pronunciation: "/ˈbluːberi/"),
        "raspberry": .init(chinese: "树莓", pronunciation: "/ˈræzberi/"),
        "blackberry": .init(chinese: "黑莓", pronunciation: "/ˈblækberi/"),
        "coconut": .init(chinese: "椰子", pronunciation: "/ˈkoʊkənʌt/"),
        "papaya": .init(chinese: "木瓜", pronunciation: "/pəˈpaɪə/"),
        "pomegranate": .init(chinese: "石榴", pronunciation: "/ˈpɑːmɪɡrænɪt/"),
        "grapefruit": .init(chinese: "西柚", pronunciation: "/ˈɡreɪpfruːt/"),
        "plum": .init(chinese: "李子", pronunciation: "/plʌm/"),
        "apricot": .init(chinese: "杏子", pronunciation: "/ˈeɪprɪkɑːt/"),
        "fig": .init(chinese: "无花果", pronunciation: "/fɪɡ/"),
        "lime": .init(chinese: "青柠", pronunciation: "/laɪm/"),
        "passion fruit": .init(chinese: "百香果", pronunciation: "/ˈpæʃən fruːt/"),

        // Vegetables
        "carrot": .init(chinese: "胡萝卜", pronunciation: "/ˈkærət/"),
        "tomato": .init(chinese: "番茄", pronunciation: "/təˈmeɪtoʊ/"),
        "potato": .init(chinese: "土豆", pronunciation: "/pəˈteɪtoʊ/"),
        "onion": .init(chinese: "洋葱", pronunciation: "/ˈʌnjən/"),
        "garlic": .init(chinese: "大蒜", pronunciation: "/ˈɡɑːrlɪk/"),
        "broccoli": .init(chinese: "西兰花", pronunciation: "/ˈbrɑːkəli/"),
        "lettuce": .init(chinese: "生菜", pronunciation: "/ˈletɪs/"),
        "cucumber": .init(chinese: "黄瓜", pronunciation: "/ˈkjuːkʌmbər/"),
        "corn": .init(chinese: "玉米", pronunciation: "/kɔːrn/"),
        "pepper": .init(chinese: "辣椒", pronunciation: "/ˈpepər/"),
        "eggplant": .init(chinese: "茄子", pronunciation: "/ˈeɡplænt/"),
        "mushroom": .init(chinese: "蘑菇", pronunciation: "/ˈmʌʃruːm/"),
        "cabbage": .init(chinese: "卷心菜", pronunciation: "/ˈkæbɪdʒ/"),
        "cauliflower": .init(chinese: "花椰菜", pronunciation: "/ˈkɑːliflaʊər/"),
        "spinach": .init(chinese: "菠菜", pronunciation: "/ˈspɪnɪtʃ/"),
        "celery": .init(chinese: "芹菜", pronunciation: "/ˈseləri/"),
        "radish": .init(chinese: "萝卜", pronunciation: "/ˈrædɪʃ/"),
        "pumpkin": .init(chinese: "南瓜", pronunciation: "/ˈpʌmpkɪn/"),
        "squash": .init(chinese: "南瓜类蔬菜", pronunciation: "/skwɑːʃ/"),
        "sweet potato": .init(chinese: "红薯", pronunciation: "/ˌswiːt pəˈteɪtoʊ/"),
        "bean": .init(chinese: "豆子", pronunciation: "/biːn/"),
        "pea": .init(chinese: "豌豆", pronunciation: "/piː/"),
        "asparagus": .init(chinese: "芦笋", pronunciation: "/əˈspærəɡəs/"),
        "zucchini": .init(chinese: "西葫芦", pronunciation: "/zuːˈkiːni/"),

        // Food, Snacks & Drinks
        "bread": .init(chinese: "面包", pronunciation: "/bred/", category: "food"),
        "rice": .init(chinese: "米饭", pronunciation: "/raɪs/", category: "food"),
        "noodles": .init(chinese: "面条", pronunciation: "/ˈnuːdlz/", category: "food"),
        "egg": .init(chinese: "鸡蛋", pronunciation: "/eɡ/", category: "food"),
        "meat": .init(chinese: "肉", pronunciation: "/miːt/", category: "food"),
        "sandwich": .init(chinese: "三明治", pronunciation: "/ˈsænwɪtʃ/", category: "food"),
        "pizza": .init(chinese: "披萨", pronunciation: "/ˈpiːtsə/", category: "food"),
        "cake": .init(chinese: "蛋糕", pronunciation: "/keɪk/", category: "snack"),
        "cookie": .init(chinese: "饼干", pronunciation: "/ˈkʊki/", category: "snack"),
        "candy": .init(chinese: "糖果", pronunciation: "/ˈkændi/", category: "snack"),
        "chips": .init(chinese: "薯片", pronunciation: "/tʃɪps/", category: "snack"),
        "chocolate": .init(chinese: "巧克力", pronunciation: "/ˈtʃɑːklət/", category: "snack"),
        "ice cream": .init(chinese: "冰淇淋", pronunciation: "/ˌaɪs ˈkriːm/", category: "snack"),
        "coffee": .init(chinese: "咖啡", pronunciation: "/ˈkɔːfi/", category: "drink"),
        "tea": .init(chinese: "茶", pronunciation: "/tiː/", category: "drink"),
        "juice": .init(chinese: "果汁", pronunciation: "/dʒuːs/", category: "drink"),
        "milk": .init(chinese: "牛奶", pronunciation: "/mɪlk/", category: "drink"),
        "water": .init(chinese: "水", pronunciation: "/ˈwɔːtər/", category: "drink"),
        "soda": .init(chinese: "汽水", pronunciation: "/ˈsoʊdə/", category: "drink"),
        "dumpling": .init(chinese: "饺子", pronunciation: "/ˈdʌmplɪŋ/", category: "food"),
        "steamed bun": .init(chinese: "包子", pronunciation: "/ˌstiːmd ˈbʌn/", category: "food"),
        "hamburger": .init(chinese: "汉堡包", pronunciation: "/ˈhæmbɜːrɡər/", category: "food"),
        "hot dog": .init(chinese: "热狗", pronunciation: "/ˈhɑːt dɔːɡ/", category: "food"),
        "sushi": .init(chinese: "寿司", pronunciation: "/ˈsuːʃi/", category: "food"),
        "soup": .init(chinese: "汤", pronunciation: "/suːp/", category: "food"),
        "salad": .init(chinese: "沙拉", pronunciation: "/ˈsæləd/", category: "food"),
        "sausage": .init(chinese: "香肠", pronunciation: "/ˈsɔːsɪdʒ/", category: "food"),
        "steak": .init(chinese: "牛排", pronunciation: "/steɪk/", category: "food"),
        "pancake": .init(chinese: "煎饼", pronunciation: "/ˈpænkeɪk/", category: "food"),
        "waffle": .init(chinese: "华夫饼", pronunciation: "/ˈwɑːfəl/", category: "snack"),
        "yogurt": .init(chinese: "酸奶", pronunciation: "/ˈjoʊɡərt/", category: "food"),
        "popcorn": .init(chinese: "爆米花", pronunciation: "/ˈpɑːpkɔːrn/", category: "snack"),
        "donut": .init(chinese: "甜甜圈", pronunciation: "/ˈdoʊnʌt/", category: "snack"),
        "cracker": .init(chinese: "薄脆饼干", pronunciation: "/ˈkrækər/", category: "snack"),
        "biscuit": .init(chinese: "饼干", pronunciation: "/ˈbɪskɪt/", category: "snack"),
        "pie": .init(chinese: "派", pronunciation: "/paɪ/", category: "snack"),
        "jam": .init(chinese: "果酱", pronunciation: "/dʒæm/", category: "food"),
        "honey": .init(chinese: "蜂蜜", pronunciation: "/ˈhʌni/", category: "food"),
        "smoothie": .init(chinese: "冰沙", pronunciation: "/ˈsmuːði/", category: "drink"),
        "lemonade": .init(chinese: "柠檬水", pronunciation: "/ˌleməˈneɪd/", category: "drink"),
        "cola": .init(chinese: "可乐", pronunciation: "/ˈkoʊlə/", category: "drink"),
        "cocoa": .init(chinese: "可可饮料", pronunciation: "/ˈkoʊkoʊ/", category: "drink"),
        "milkshake": .init(chinese: "奶昔", pronunciation: "/ˈmɪlkʃeɪk/", category: "drink"),
        "beer": .init(chinese: "啤酒", pronunciation: "/bɪr/", category: "drink"),
        "wine": .init(chinese: "葡萄酒", pronunciation: "/waɪn/", category: "drink"),

        // Daily Objects
        "book": .init(chinese: "书", pronunciation: "/bʊk/"),
        "bottle": .init(chinese: "瓶子", pronunciation: "/ˈbɑːtl/"),
        "cup": .init(chinese: "杯子", pronunciation: "/kʌp/"),
        "chair": .init(chinese: "椅子", pronunciation: "/tʃer/"),
        "table": .init(chinese: "桌子", pronunciation: "/ˈteɪbəl/"),
        "phone": .init(chinese: "手机", pronunciation: "/foʊn/"),
        "laptop": .init(chinese: "笔记本电脑", pronunciation: "/ˈlæptɑːp/"),
        "computer": .init(chinese: "电脑", pronunciation: "/kəmˈpjuːtər/"),
        "keyboard": .init(chinese: "键盘", pronunciation: "/ˈkiːbɔːrd/"),
        "mouse": .init(chinese: "鼠标", pronunciation: "/maʊs/"),
        "monitor": .init(chinese: "显示器", pronunciation: "/ˈmɑːnɪtər/"),
        "clock": .init(chinese: "时钟", pronunciation: "/klɑːk/"),
        "watch": .init(chinese: "手表", pronunciation: "/wɑːtʃ/"),
        "glasses": .init(chinese: "眼镜", pronunciation: "/ˈɡlæsɪz/"),
        "umbrella": .init(chinese: "雨伞", pronunciation: "/ʌmˈbrelə/"),
        "bag": .init(chinese: "包", pronunciation: "/bæɡ/"),
        "backpack": .init(chinese: "背包", pronunciation: "/ˈbækpæk/"),
        "wallet": .init(chinese: "钱包", pronunciation: "/ˈwɑːlɪt/"),
        "key": .init(chinese: "钥匙", pronunciation: "/kiː/"),
        "pen": .init(chinese: "笔", pronunciation: "/pen/"),
        "pencil": .init(chinese: "铅笔", pronunciation: "/ˈpensəl/"),
        "notebook": .init(chinese: "笔记本", pronunciation: "/ˈnoʊtbʊk/"),

        // Personal Care
        "ear pick": .init(chinese: "挖耳勺", pronunciation: "/ˈɪr pɪk/",
                          category: "personal-care", synonyms: ["ear cleaner", "ear spoon"]),
        "earwax remover": .init(chinese: "耳垢清洁器", pronunciation: "/ˈɪrˌwæks rɪˈmuːvər/",
                                category: "personal-care", synonyms: ["ear pick"]),
        "cotton swab": .init(chinese: "棉签", pronunciation: "/ˈkɑːtn swɑːb/",
                             category: "personal-care"),
        "toothpick": .init(chinese: "牙签", pronunciation: "/ˈtuːθpɪk/",
                           category: "personal-care"),
        "tweezers": .init(chinese: "镊子", pronunciation: "/ˈtwiːzərz/",
                          category: "personal-care"),
        "toothbrush": .init(chinese: "牙刷", pronunciation: "/ˈtuːθbrʌʃ/",
                            category: "personal-care"),
        "toothpaste": .init(chinese: "牙膏", pronunciation: "/ˈtuːθpeɪst/",
                            category: "personal-care"),
        "soap": .init(chinese: "肥皂", pronunciation: "/soʊp/", category: "personal-care"),
        "towel": .init(chinese: "毛巾", pronunciation: "/ˈtaʊəl/", category: "personal-care"),
        "comb": .init(chinese: "梳子", pronunciation: "/koʊm/", category: "personal-care"),

        // Medicine & Supplements
        "tablet": .init(chinese: "药片", pronunciation: "/ˈtæblət/", category: "medicine"),
        "pill": .init(chinese: "药丸", pronunciation: "/pɪl/", category: "medicine"),
        "capsule": .init(chinese: "胶囊", pronunciation: "/ˈkæpsuːl/", category: "medicine"),
        "syrup": .init(chinese: "糖浆", pronunciation: "/ˈsɪrəp/", category: "medicine"),
        "ointment": .init(chinese: "药膏", pronunciation: "/ˈɔɪntmənt/", category: "medicine"),
        "cream": .init(chinese: "乳膏", pronunciation: "/kriːm/", category: "medicine"),
        "spray": .init(chinese: "喷雾", pronunciation: "/spreɪ/", category: "medicine"),
        "inhaler": .init(chinese: "吸入器", pronunciation: "/ɪnˈheɪlər/", category: "medicine"),
        "eye drops": .init(chinese: "眼药水", pronunciation: "/ˈaɪ drɑːps/", category: "medicine"),
        "nasal spray": .init(chinese: "鼻喷雾剂", pronunciation: "/ˈneɪzəl spreɪ/", category: "medicine"),
        "lozenge": .init(chinese: "含片", pronunciation: "/ˈlɑːzɪndʒ/", category: "medicine"),
        "gel": .init(chinese: "凝胶", pronunciation: "/dʒel/", category: "medicine"),
        "vitamin": .init(chinese: "维生素", pronunciation: "/ˈvaɪtəmɪn/", category: "supplement"),
        "supplement": .init(chinese: "保健品", pronunciation: "/ˈsʌpləmənt/", category: "supplement"),
        "protein powder": .init(chinese: "蛋白粉", pronunciation: "/ˈproʊtiːn ˈpaʊdər/",
                                category: "supplement"),
        "fish oil": .init(chinese: "鱼油", pronunciation: "/ˈfɪʃ ɔɪl/", category: "supplement"),
        "multivitamin": .init(chinese: "复合维生素", pronunciation: "/ˌmʌltiˈvaɪtəmɪn/", category: "supplement"),
        "bandage": .init(chinese: "绷带", pronunciation: "/ˈbændɪdʒ/", category: "medicine"),
        "thermometer": .init(chinese: "温度计", pronunciation: "/θərˈmɑːmɪtər/",
                             category: "medicine"),

        // Household Supplies
        "tissue": .init(chinese: "纸巾", pronunciation: "/ˈtɪʃuː/", category: "household"),
        "scissors": .init(chinese: "剪刀", pronunciation: "/ˈsɪzərz/", category: "household"),
        "ruler": .init(chinese: "尺子", pronunciation: "/ˈruːlər/", category: "education"),
        "eraser": .init(chinese: "橡皮", pronunciation: "/ɪˈreɪsər/", category: "education"),
        "basket": .init(chinese: "篮子", pronunciation: "/ˈbæskɪt/", category: "household"),
        "box": .init(chinese: "盒子", pronunciation: "/bɑːks/", category: "household"),
        "broom": .init(chinese: "扫帚", pronunciation: "/bruːm/", category: "household"),
        "mop": .init(chinese: "拖把", pronunciation: "/mɑːp/", category: "household"),
        "vacuum": .init(chinese: "吸尘器", pronunciation: "/ˈvækjuːm/", category: "household"),
        "candle": .init(chinese: "蜡烛", pronunciation: "/ˈkændəl/", category: "household"),
        "calendar": .init(chinese: "日历", pronunciation: "/ˈkælɪndər/", category: "household"),
        "detergent": .init(chinese: "洗涤剂", pronunciation: "/dɪˈtɜːrdʒənt/", category: "household"),
        "hair dryer": .init(chinese: "吹风机", pronunciation: "/ˈher ˌdraɪər/", category: "household"),
        "iron": .init(chinese: "熨斗", pronunciation: "/ˈaɪərn/", category: "household"),
        "tape": .init(chinese: "胶带", pronunciation: "/teɪp/", category: "household"),
        "glue": .init(chinese: "胶水", pronunciation: "/ɡluː/", category: "household"),

        // Animals
        "dog": .init(chinese: "狗", pronunciation: "/dɔːɡ/"),
        "cat": .init(chinese: "猫", pronunciation: "/kæt/"),
        "bird": .init(chinese: "鸟", pronunciation: "/bɜːrd/"),
        "fish": .init(chinese: "鱼", pronunciation: "/fɪʃ/"),
        "rabbit": .init(chinese: "兔子", pronunciation: "/ˈræbɪt/"),
        "turtle": .init(chinese: "乌龟", pronunciation: "/ˈtɜːrsəl/"),
        "hamster": .init(chinese: "仓鼠", pronunciation: "/ˈhæmstər/"),
        "horse": .init(chinese: "马", pronunciation: "/hɔːrs/", category: "animal"),
        "cow": .init(chinese: "奶牛", pronunciation: "/kaʊ/", category: "animal"),
        "pig": .init(chinese: "猪", pronunciation: "/pɪɡ/", category: "animal"),
        "sheep": .init(chinese: "绵羊", pronunciation: "/ʃiːp/", category: "animal"),
        "goat": .init(chinese: "山羊", pronunciation: "/ɡoʊt/", category: "animal"),
        "duck": .init(chinese: "鸭子", pronunciation: "/dʌk/", category: "animal"),
        "chicken": .init(chinese: "鸡", pronunciation: "/ˈtʃɪkɪn/", category: "animal"),
        "elephant": .init(chinese: "大象", pronunciation: "/ˈelɪfənt/", category: "animal"),
        "lion": .init(chinese: "狮子", pronunciation: "/ˈlaɪən/", category: "animal"),
        "tiger": .init(chinese: "老虎", pronunciation: "/ˈtaɪɡər/", category: "animal"),
        "monkey": .init(chinese: "猴子", pronunciation: "/ˈmʌŋki/", category: "animal"),
        "bear": .init(chinese: "熊", pronunciation: "/ber/", category: "animal"),
        "panda": .init(chinese: "熊猫", pronunciation: "/ˈpændə/", category: "animal"),
        "fox": .init(chinese: "狐狸", pronunciation: "/fɑːks/", category: "animal"),
        "deer": .init(chinese: "鹿", pronunciation: "/dɪr/", category: "animal"),
        "zebra": .init(chinese: "斑马", pronunciation: "/ˈziːbrə/", category: "animal"),
        "giraffe": .init(chinese: "长颈鹿", pronunciation: "/dʒəˈræf/", category: "animal"),
        "penguin": .init(chinese: "企鹅", pronunciation: "/ˈpeŋɡwɪn/", category: "animal"),
        "crocodile": .init(chinese: "鳄鱼", pronunciation: "/ˈkrɑːkədaɪl/", category: "animal"),
        "snake": .init(chinese: "蛇", pronunciation: "/sneɪk/", category: "animal"),
        "frog": .init(chinese: "青蛙", pronunciation: "/frɑːɡ/", category: "animal"),
        "butterfly": .init(chinese: "蝴蝶", pronunciation: "/ˈbʌtərflaɪ/", category: "animal"),
        "bee": .init(chinese: "蜜蜂", pronunciation: "/biː/", category: "animal"),
        "spider": .init(chinese: "蜘蛛", pronunciation: "/ˈspaɪdər/", category: "animal"),
        "dolphin": .init(chinese: "海豚", pronunciation: "/ˈdɑːlfɪn/", category: "animal"),
        "whale": .init(chinese: "鲸鱼", pronunciation: "/weɪl/", category: "animal"),

        // Nature
        "tree": .init(chinese: "树", pronunciation: "/triː/"),
        "flower": .init(chinese: "花", pronunciation: "/ˈflaʊər/"),
        "leaf": .init(chinese: "叶子", pronunciation: "/liːf/"),
        "grass": .init(chinese: "草", pronunciation: "/ɡræs/"),
        "rock": .init(chinese: "石头", pronunciation: "/rɑːk/"),
        "cloud": .init(chinese: "云", pronunciation: "/klaʊd/"),
        "sun": .init(chinese: "太阳", pronunciation: "/sʌn/"),
        "moon": .init(chinese: "月亮", pronunciation: "/muːn/"),
        "star": .init(chinese: "星星", pronunciation: "/stɑːr/"),
        "mountain": .init(chinese: "山", pronunciation: "/ˈmaʊntən/"),
        "river": .init(chinese: "河流", pronunciation: "/ˈrɪvər/"),
        "stream": .init(chinese: "溪流", pronunciation: "/striːm/"),
        "lake": .init(chinese: "湖泊", pronunciation: "/leɪk/"),
        "beach": .init(chinese: "海滩", pronunciation: "/biːtʃ/"),
        "waterfall": .init(chinese: "瀑布", pronunciation: "/ˈwɔːtərfɔːl/"),
        "cliff": .init(chinese: "悬崖", pronunciation: "/klɪf/"),
        "cave": .init(chinese: "洞穴", pronunciation: "/keɪv/"),
        "forest": .init(chinese: "森林", pronunciation: "/ˈfɔːrɪst/"),
        "canyon": .init(chinese: "峡谷", pronunciation: "/ˈkænjən/"),
        "island": .init(chinese: "岛屿", pronunciation: "/ˈaɪlənd/"),
        "glacier": .init(chinese: "冰川", pronunciation: "/ˈɡleɪʃər/"),
        "volcano": .init(chinese: "火山", pronunciation: "/vɑːlˈkeɪnoʊ/"),
        "rock formation": .init(chinese: "岩层", pronunciation: "/rɑːk fɔːrˈmeɪʃən/"),
        "plant": .init(chinese: "植物", pronunciation: "/plænt/", category: "plant"),
        "bush": .init(chinese: "灌木", pronunciation: "/bʊʃ/", category: "plant"),
        "cactus": .init(chinese: "仙人掌", pronunciation: "/ˈkæktəs/", category: "plant"),
        "bamboo": .init(chinese: "竹子", pronunciation: "/bæmˈbuː/", category: "plant"),
        "rose": .init(chinese: "玫瑰", pronunciation: "/roʊz/", category: "plant"),
        "sunflower": .init(chinese: "向日葵", pronunciation: "/ˈsʌnˌflaʊər/", category: "plant"),
        "fern": .init(chinese: "蕨类植物", pronunciation: "/fɜːrn/", category: "plant"),
        "tulip": .init(chinese: "郁金香", pronunciation: "/ˈtuːlɪp/", category: "plant"),
        "lily": .init(chinese: "百合", pronunciation: "/ˈlɪli/", category: "plant"),
        "orchid": .init(chinese: "兰花", pronunciation: "/ˈɔːrkɪd/", category: "plant"),
        "daisy": .init(chinese: "雏菊", pronunciation: "/ˈdeɪzi/", category: "plant"),
        "moss": .init(chinese: "苔藓", pronunciation: "/mɔːs/", category: "plant"),
        "vine": .init(chinese: "藤蔓", pronunciation: "/vaɪn/", category: "plant"),
        "palm tree": .init(chinese: "棕榈树", pronunciation: "/ˈpɑːm triː/", category: "plant"),
        "pine tree": .init(chinese: "松树", pronunciation: "/ˈpaɪn triː/", category: "plant"),

        // Clothing
        "shirt": .init(chinese: "衬衫", pronunciation: "/ʃɜːrt/"),
        "pants": .init(chinese: "裤子", pronunciation: "/pænts/"),
        "dress": .init(chinese: "连衣裙", pronunciation: "/dres/"),
        "shoe": .init(chinese: "鞋子", pronunciation: "/ʃuː/"),
        "hat": .init(chinese: "帽子", pronunciation: "/hæt/"),
        "jacket": .init(chinese: "夹克", pronunciation: "/ˈdʒækɪt/"),
        "sock": .init(chinese: "袜子", pronunciation: "/sɑːk/"),
        "glove": .init(chinese: "手套", pronunciation: "/ɡlʌv/"),
        "scarf": .init(chinese: "围巾", pronunciation: "/skɑːrf/"),
        "coat": .init(chinese: "外套", pronunciation: "/koʊt/", category: "clothing"),
        "sweater": .init(chinese: "毛衣", pronunciation: "/ˈswetər/", category: "clothing"),
        "skirt": .init(chinese: "裙子", pronunciation: "/skɜːrt/", category: "clothing"),
        "jeans": .init(chinese: "牛仔裤", pronunciation: "/dʒiːnz/", category: "clothing"),
        "shorts": .init(chinese: "短裤", pronunciation: "/ʃɔːrts/", category: "clothing"),
        "boots": .init(chinese: "靴子", pronunciation: "/buːts/", category: "clothing"),
        "tie": .init(chinese: "领带", pronunciation: "/taɪ/", category: "clothing"),
        "belt": .init(chinese: "腰带", pronunciation: "/belt/", category: "clothing"),
        "sneaker": .init(chinese: "运动鞋", pronunciation: "/ˈsniːkər/", category: "clothing"),
        "sandal": .init(chinese: "凉鞋", pronunciation: "/ˈsændəl/", category: "clothing"),
        "raincoat": .init(chinese: "雨衣", pronunciation: "/ˈreɪnkoʊt/", category: "clothing"),
        "hoodie": .init(chinese: "连帽衫", pronunciation: "/ˈhʊdi/", category: "clothing"),
        "cap": .init(chinese: "鸭舌帽", pronunciation: "/kæp/", category: "clothing"),
        "swimsuit": .init(chinese: "泳衣", pronunciation: "/ˈswɪmsuːt/", category: "clothing"),
        "pajamas": .init(chinese: "睡衣", pronunciation: "/pəˈdʒɑːməz/", category: "clothing"),
        "necklace": .init(chinese: "项链", pronunciation: "/ˈnekləs/", category: "clothing"),
        "ring": .init(chinese: "戒指", pronunciation: "/rɪŋ/", category: "clothing"),
        "earrings": .init(chinese: "耳环", pronunciation: "/ˈɪrɪŋz/", category: "clothing"),
        "bracelet": .init(chinese: "手链", pronunciation: "/ˈbreɪslət/", category: "clothing"),
        "sunglasses": .init(chinese: "太阳镜", pronunciation: "/ˈsʌnɡlæsɪz/", category: "clothing"),

        // Kitchen
        "plate": .init(chinese: "盘子", pronunciation: "/pleɪt/"),
        "bowl": .init(chinese: "碗", pronunciation: "/boʊl/"),
        "fork": .init(chinese: "叉子", pronunciation: "/fɔːrk/"),
        "knife": .init(chinese: "刀", pronunciation: "/naɪf/"),
        "spoon": .init(chinese: "勺子", pronunciation: "/spuːn/"),
        "glass": .init(chinese: "玻璃杯", pronunciation: "/ɡlæs/"),
        "mug": .init(chinese: "马克杯", pronunciation: "/mʌɡ/"),
        "pot": .init(chinese: "锅", pronunciation: "/pɑːt/"),
        "pan": .init(chinese: "平底锅", pronunciation: "/pæn/"),
        "spatula": .init(chinese: "锅铲", pronunciation: "/ˈspætʃələ/"),

        // Electronics
        "camera": .init(chinese: "相机", pronunciation: "/ˈkæmərə/"),
        "headphones": .init(chinese: "耳机", pronunciation: "/ˈhedfoʊnz/"),
        "speaker": .init(chinese: "扬声器", pronunciation: "/ˈspiːkər/"),
        "remote": .init(chinese: "遥控器", pronunciation: "/rɪˈmoʊt/"),
        "charger": .init(chinese: "充电器", pronunciation: "/ˈtʃɑːrdʒər/"),
        "battery": .init(chinese: "电池", pronunciation: "/ˈbætəri/"),
        "tablet computer": .init(chinese: "平板电脑", pronunciation: "/ˈtæblət kəmˌpjuːtər/",
                                category: "electronics"),
        "television": .init(chinese: "电视", pronunciation: "/ˈtelɪvɪʒən/", category: "electronics"),
        "game console": .init(chinese: "游戏机", pronunciation: "/ˈɡeɪm kənˌsoʊl/",
                              category: "electronics"),
        "smartwatch": .init(chinese: "智能手表", pronunciation: "/ˈsmɑːrtwɑːtʃ/",
                            category: "electronics"),
        "microphone": .init(chinese: "麦克风", pronunciation: "/ˈmaɪkrəfoʊn/",
                            category: "electronics"),
        "projector": .init(chinese: "投影仪", pronunciation: "/prəˈdʒektər/",
                           category: "electronics"),
        "smartphone": .init(chinese: "智能手机", pronunciation: "/ˈsmɑːrtfoʊn/", category: "electronics"),
        "earbud": .init(chinese: "入耳式耳机", pronunciation: "/ˈɪrbʌd/", category: "electronics"),
        "router": .init(chinese: "路由器", pronunciation: "/ˈraʊtər/", category: "electronics"),
        "printer": .init(chinese: "打印机", pronunciation: "/ˈprɪntər/", category: "electronics"),
        "refrigerator": .init(chinese: "冰箱", pronunciation: "/rɪˈfrɪdʒəreɪtər/", category: "household"),

        // Furniture
        "bed": .init(chinese: "床", pronunciation: "/bed/"),
        "sofa": .init(chinese: "沙发", pronunciation: "/ˈsoʊfə/"),
        "lamp": .init(chinese: "灯", pronunciation: "/læmp/"),
        "shelf": .init(chinese: "架子", pronunciation: "/ʃelf/"),
        "cabinet": .init(chinese: "柜子", pronunciation: "/ˈkæbɪnət/"),
        "mirror": .init(chinese: "镜子", pronunciation: "/ˈmɪrər/"),
        "pillow": .init(chinese: "枕头", pronunciation: "/ˈpɪloʊ/"),
        "blanket": .init(chinese: "毯子", pronunciation: "/ˈblæŋkɪt/"),

        // Books, Toys & Learning
        "textbook": .init(chinese: "教科书", pronunciation: "/ˈtekstbʊk/", category: "book"),
        "magazine": .init(chinese: "杂志", pronunciation: "/ˌmæɡəˈziːn/", category: "book"),
        "newspaper": .init(chinese: "报纸", pronunciation: "/ˈnuːzˌpeɪpər/", category: "book"),
        "dictionary": .init(chinese: "词典", pronunciation: "/ˈdɪkʃəneri/", category: "book"),
        "comic book": .init(chinese: "漫画书", pronunciation: "/ˈkɑːmɪk bʊk/", category: "book"),
        "toy": .init(chinese: "玩具", pronunciation: "/tɔɪ/", category: "toy"),
        "doll": .init(chinese: "玩偶", pronunciation: "/dɑːl/", category: "toy"),
        "ball": .init(chinese: "球", pronunciation: "/bɔːl/", category: "toy"),
        "blocks": .init(chinese: "积木", pronunciation: "/blɑːks/", category: "toy"),
        "puzzle": .init(chinese: "拼图", pronunciation: "/ˈpʌzəl/", category: "toy"),
        "teddy bear": .init(chinese: "泰迪熊", pronunciation: "/ˈtedi ber/", category: "toy"),
        "globe": .init(chinese: "地球仪", pronunciation: "/ɡloʊb/", category: "education"),
        "map": .init(chinese: "地图", pronunciation: "/mæp/", category: "education"),
        "calculator": .init(chinese: "计算器", pronunciation: "/ˈkælkjəleɪtər/",
                            category: "education"),
        "microscope": .init(chinese: "显微镜", pronunciation: "/ˈmaɪkrəskoʊp/",
                            category: "education"),
        "blackboard": .init(chinese: "黑板", pronunciation: "/ˈblækbɔːrd/",
                            category: "education"),
        "whiteboard": .init(chinese: "白板", pronunciation: "/ˈwaɪtbɔːrd/",
                            category: "education"),
        "novel": .init(chinese: "小说", pronunciation: "/ˈnɑːvəl/", category: "book"),
        "workbook": .init(chinese: "练习册", pronunciation: "/ˈwɜːrkbʊk/", category: "book"),
        "storybook": .init(chinese: "故事书", pronunciation: "/ˈstɔːribʊk/", category: "book"),
        "robot": .init(chinese: "机器人玩具", pronunciation: "/ˈroʊbɑːt/", category: "toy"),
        "crayon": .init(chinese: "蜡笔", pronunciation: "/ˈkreɪɑːn/", category: "education"),
        "marker": .init(chinese: "马克笔", pronunciation: "/ˈmɑːrkər/", category: "education"),
        "glue stick": .init(chinese: "固体胶", pronunciation: "/ˈɡluː stɪk/", category: "education"),
        "protractor": .init(chinese: "量角器", pronunciation: "/proʊˈtræktər/", category: "education"),
        "paintbrush": .init(chinese: "画笔", pronunciation: "/ˈpeɪntbrʌʃ/", category: "education"),

        // Places, Architecture, Art & Performance
        "park": .init(chinese: "公园", pronunciation: "/pɑːrk/", category: "place"),
        "playground": .init(chinese: "游乐场", pronunciation: "/ˈpleɪɡraʊnd/", category: "place"),
        "amusement park": .init(chinese: "游乐园", pronunciation: "/əˈmjuːzmənt pɑːrk/", category: "place"),
        "museum": .init(chinese: "博物馆", pronunciation: "/mjuˈziːəm/", category: "place"),
        "library": .init(chinese: "图书馆", pronunciation: "/ˈlaɪbreri/", category: "place"),
        "theater": .init(chinese: "剧院", pronunciation: "/ˈθiːətər/", category: "place"),
        "stadium": .init(chinese: "体育场", pronunciation: "/ˈsteɪdiəm/", category: "place"),
        "zoo": .init(chinese: "动物园", pronunciation: "/zuː/", category: "place"),
        "aquarium": .init(chinese: "水族馆", pronunciation: "/əˈkweriəm/", category: "place"),
        "classroom": .init(chinese: "教室", pronunciation: "/ˈklæsruːm/", category: "education"),
        "restaurant": .init(chinese: "餐厅", pronunciation: "/ˈrestrɑːnt/", category: "place"),
        "supermarket": .init(chinese: "超市", pronunciation: "/ˈsuːpərmɑːrkɪt/", category: "place"),
        "church": .init(chinese: "教堂", pronunciation: "/tʃɜːrtʃ/", category: "architecture"),
        "temple": .init(chinese: "寺庙", pronunciation: "/ˈtempəl/", category: "architecture"),
        "castle": .init(chinese: "城堡", pronunciation: "/ˈkæsəl/", category: "architecture"),
        "tower": .init(chinese: "塔", pronunciation: "/ˈtaʊər/", category: "architecture"),
        "bridge": .init(chinese: "桥", pronunciation: "/brɪdʒ/", category: "architecture"),
        "tunnel": .init(chinese: "隧道", pronunciation: "/ˈtʌnəl/", category: "architecture"),
        "road": .init(chinese: "道路", pronunciation: "/roʊd/", category: "place"),
        "fountain": .init(chinese: "喷泉", pronunciation: "/ˈfaʊntən/", category: "place"),
        "scenic area": .init(chinese: "景区", pronunciation: "/ˈsiːnɪk ˌeriə/", category: "place"),
        "landmark": .init(chinese: "地标", pronunciation: "/ˈlændmɑːrk/", category: "architecture"),
        "monument": .init(chinese: "纪念碑", pronunciation: "/ˈmɑːnjumənt/", category: "architecture"),
        "house": .init(chinese: "房屋", pronunciation: "/haʊs/", category: "architecture"),
        "apartment building": .init(chinese: "公寓楼", pronunciation: "/əˈpɑːrtmənt ˌbɪldɪŋ/", category: "architecture"),
        "skyscraper": .init(chinese: "摩天大楼", pronunciation: "/ˈskaɪskreɪpər/", category: "architecture"),
        "statue": .init(chinese: "雕像", pronunciation: "/ˈstætʃuː/", category: "art"),
        "sculpture": .init(chinese: "雕塑", pronunciation: "/ˈskʌlptʃər/", category: "art"),
        "painting": .init(chinese: "绘画", pronunciation: "/ˈpeɪntɪŋ/", category: "art"),
        "mural": .init(chinese: "壁画", pronunciation: "/ˈmjʊrəl/", category: "art"),
        "portrait": .init(chinese: "肖像画", pronunciation: "/ˈpɔːrtrət/", category: "art"),
        "drawing": .init(chinese: "画作", pronunciation: "/ˈdrɔːɪŋ/", category: "art"),
        "sketch": .init(chinese: "素描", pronunciation: "/sketʃ/", category: "art"),
        "photograph": .init(chinese: "照片", pronunciation: "/ˈfoʊtəɡræf/", category: "art"),
        "concert": .init(chinese: "音乐会", pronunciation: "/ˈkɑːnsɜːrt/", category: "performance"),
        "dance": .init(chinese: "舞蹈", pronunciation: "/dæns/", category: "performance"),
        "parade": .init(chinese: "游行表演", pronunciation: "/pəˈreɪd/", category: "performance"),
        "ballet": .init(chinese: "芭蕾舞", pronunciation: "/bæˈleɪ/", category: "performance"),
        "play": .init(chinese: "戏剧表演", pronunciation: "/pleɪ/", category: "performance"),

        // Vehicles
        "car": .init(chinese: "汽车", pronunciation: "/kɑːr/"),
        "bicycle": .init(chinese: "自行车", pronunciation: "/ˈbaɪsɪkəl/"),
        "motorcycle": .init(chinese: "摩托车", pronunciation: "/ˈmoʊtərsɑɪkəl/"),
        "bus": .init(chinese: "公共汽车", pronunciation: "/bʌs/"),
        "train": .init(chinese: "火车", pronunciation: "/treɪn/"),
        "airplane": .init(chinese: "飞机", pronunciation: "/ˈerpleɪn/"),
        "boat": .init(chinese: "船", pronunciation: "/boʊt/"),
        "truck": .init(chinese: "卡车", pronunciation: "/trʌk/"),
    ]

    private static let aliases: [String: String] = [
        "cell phone": "phone",
        "cellphone": "phone",
        "mobile phone": "phone",
        "iphone": "phone",
        "ipad": "tablet computer",
        "tablet pc": "tablet computer",
        "couch": "sofa",
        "automobile": "car",
        "vehicle": "car",
        "bike": "bicycle",
        "motorbike": "motorcycle",
        "spectacles": "glasses",
        "eyeglasses": "glasses",
        "sneakers": "sneaker",
        "trainers": "sneaker",
        "tee shirt": "shirt",
        "t-shirt": "shirt",
        "jacket": "jacket",
        "tv": "television",
        "remote control": "remote",
        "earphones": "headphones",
        "earbuds": "earbud",
        "rucksack": "backpack",
        "purse": "bag",
        "fridge": "refrigerator",
        "refrigerator": "refrigerator",
        "ear cleaner": "ear pick",
        "ear spoon": "ear pick",
        "ear pick tool": "ear pick",
        "ear cleaning tool": "ear pick",
        "earwax removal tool": "earwax remover",
        "ear wax remover": "earwax remover"
    ]

    /// Returns the display form used by the word book and removes common
    /// inflection noise without requiring a full static dictionary.
    static func canonicalWord(for word: String) -> String {
        let key = normalizedText(word)
        if let alias = aliases[key] { return alias }
        if common[key] != nil { return key }

        let singular = singularForm(of: key)
        if common[singular] != nil { return singular }
        if let alias = aliases[singular] { return alias }
        return key
    }

    static func lemma(for word: String) -> String {
        let key = canonicalWord(for: word)
        if let definition = common[key], !definition.lemma.isEmpty {
            return definition.lemma
        }
        return key
    }

    static func definition(for word: String, modelChinese: String? = nil,
                           modelPronunciation: String? = nil) -> WordDefinition {
        let key = canonicalWord(for: word)
        if let definition = common[key] {
            return WordDefinition(
                chinese: definition.chinese,
                pronunciation: definition.pronunciation,
                lemma: definition.lemma.isEmpty ? key : definition.lemma,
                category: definition.category,
                level: definition.level,
                synonyms: definition.synonyms,
                isKnown: definition.isKnown)
        }

        let chinese = cleaned(modelChinese) ?? "待补充释义"
        let pronunciation = cleaned(modelPronunciation) ?? ""
        return WordDefinition(
            chinese: chinese,
            pronunciation: pronunciation,
            lemma: lemma(for: key),
            category: "model-generated",
            level: "unindexed",
            isKnown: false)
    }

    private static func normalizedText(_ word: String) -> String {
        let lowered = word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let pieces = lowered.split { character in
            !(character.isLetter || character == "-" || character == " ")
        }
        return pieces.joined(separator: " ")
    }

    private static func singularForm(of word: String) -> String {
        guard word.count > 3 else { return word }
        if word.hasSuffix("ies") { return String(word.dropLast(3)) + "y" }
        if word.hasSuffix("ses") || word.hasSuffix("xes") || word.hasSuffix("zes") {
            return String(word.dropLast(2))
        }
        if word.hasSuffix("s"), !word.hasSuffix("ss"), !word.hasSuffix("us") {
            return String(word.dropLast())
        }
        return word
    }

    private static func cleaned(_ value: String?) -> String? {
        guard let value else { return nil }
        let result = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return result.isEmpty ? nil : result
    }
}
