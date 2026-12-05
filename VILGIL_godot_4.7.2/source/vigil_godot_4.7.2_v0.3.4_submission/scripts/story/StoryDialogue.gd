extends RefCounted

## 依据剧情阶段和已读线索选择台词。

static func for_story(story_phase: String, day2_note_inspected: bool) -> Array[Dictionary]:
	match story_phase:
		"PIPE_DLG_1":
			return [
				{ "speaker": "???", "text": "你又是个什么东西？你在这做啥……这里到底是哪里啊？" },
				{ "speaker": "小车", "text": "&*@……&@）——（滋滋……扬声器未开启）" },
				{ "speaker": "???", "text": "怎么没反应……难道被我吓到了！？" },
			]
		"PIPE_DLG_2":
			return [
				{ "speaker": "小车", "text": "能听见我说话吗？喂——能听见吗？" },
				{ "speaker": "小车", "text": "（电流音……滋啦……）" },
				{ "speaker": "???", "text": "哇！开始说话了！！" },
			]
		"PIPE_DLG_3":
			return [
				{ "speaker": "小车", "text": "好晕好晕***** 别晃了别晃了！本尊的螺丝都要被你摇松啦！" },
				{ "speaker": "???", "text": "真的在讲话！！" },
				{ "speaker": "???", "text": "这个铁东西居然能说话，而且还出现在管道里……真神奇！" },
				{ "speaker": "小车", "text": "咳，小车本身可不会说话，现在是通过麦克风远程传话的我。" },
				{ "speaker": "小车", "text": "话说回来，你不觉得自己为什么会躲在地下设施的管道里，才是最该先解释的事吗？" },
				{ "speaker": "???", "text": "这倒是提醒我了……是啊，我怎么会在这里？我也不清楚，昏倒后一觉醒来就在陌生房间里了。" },
				{ "speaker": "???", "text": "然后还遇到一个全身漆黑、瘦高又会动的不明生物！房间里空荡荡的没处躲，我只能钻进通风管道……" },
				{ "speaker": "小车", "text": "等等，你说睡一觉就莫名其妙来到这里？这种离谱的事一般只会发生在……" },
				{ "speaker": "小车", "text": "先不说这个，管道里太窄了。对了，方便沟通起见，我叫 guy，正在主控室看着监控。" },
				{ "speaker": "Lian", "text": "guy 吗……谢谢你愿意帮我！我叫 lian。你能带我先出去吗？" },
				{ "speaker": "小车", "text": "没问题，lian，紧紧跟在我的履带后面，我带你从出口出去！" },
			]
		"ROOM_DLG_1":
			return [
				{ "speaker": "Lian", "text": "终于出来了！太好了，还是外面宽敞舒服多了……" },
				{ "speaker": "小车", "text": "先别放松，guy 正在用雷达盯着周围。你先站在我旁边——" },
				{ "speaker": "Lian", "text": "等等……通风口那里有声音！是黑东西！他又来了！！" },
			]
		"POST_BATTLE_DLG":
			return [
				{ "speaker": "Lian", "text": "呼……那个黑东西逃走了！guy，刚才那一下太帅了！" },
				{ "speaker": "小车", "text": "呜……刚才强行超载释放必杀技，本尊的电池和电机损耗太大了……得休眠养一养才行……" },
				{ "speaker": "小车", "text": "guy，快让 lian 把我机身侧面那块白色橙屏的便携终端拆下来拿在手里！" },
				{ "speaker": "小车", "text": "所有绿色 Lv.2 门的门禁权限都存在那块便携终端里，拿着它你就能自己穿行各个房间，还能和 guy 视频连线！" },
				{ "speaker": "Lian", "text": "好、好的！我拿下来了……小车辛苦你了，好好休息吧！guy，我用终端连上你电脑了！" },
			]
		"BATTERY_SWAP_ANIM":
			return [
				{ "speaker": "Lian", "text": "小车，忍一下哦……旧电池拔下来了，把新的工业电池卡进去——" },
				{ "speaker": "小车", "text": "滋啦……系统自检通过！电压 100%！本尊满血复活啦！！(✧ω✧)" },
				{ "speaker": "Lian", "text": "太好了！刚听 guy 说，唯一通往天台的逃生楼梯藏在主控室 CTRL-00 里，必须拿到红色 Lv.3 权限才能推开那扇红门……" },
				{ "speaker": "小车", "text": "放心交给本尊和 guy！等会儿拿到权限，本尊亲自护送你去 CTRL-00！——等等，后面的通风口！！" },
			]
		"DOMAIN_EXPAND_MAD":
			return [
				{ "speaker": "小车", "text": "这次可不能轻敌了 吃我这招！ 领域展开！！！！" },
			]
		"DANMAKU_VICTORY_DLG":
			if day2_note_inspected:
				return [
					{ "speaker": "小车", "text": "哼哼，见识到本尊领域展开与横向斩击的威力了吧！大获全胜！！" },
					{ "speaker": "Lian", "text": "哇——真的把那个黑东西劈开了！小车和 guy 太厉害了！！" },
					{ "speaker": "不明黑影（残响）", "text": "……纸条……密码……电脑……" },
					{ "speaker": "小车", "text": "喂 guy！它消散前居然在喊『纸条、密码、电脑』——快把之前纸条上的密码输进你右手边那台 LT-09 笔记本电脑里！" },
				]
			return [
				{ "speaker": "小车", "text": "哼哼，见识到本尊领域展开与横向斩击的威力了吧！大获全胜！！" },
				{ "speaker": "Lian", "text": "哇——真的把那个黑东西劈开了！等等，地上好像掉了一张纸条！" },
				{ "speaker": "小车", "text": "是写着密码的纸条！guy，快控着本尊按 E 捡起纸条查看密码，然后输进右手边的 LT-09 笔记本里！" },
			]
		"UPGRADE_JOY_DLG":
			return [
				{ "speaker": "小车", "text": "哔哔——！本尊的无线模块收到主控广播了！红色 Lv.3 门禁权限解锁成功！！" },
				{ "speaker": "Lian", "text": "太好了！！真的升级成功了！！我们终于可以离开这里了！！" },
				{ "speaker": "小车", "text": "这下 CAM-02 那扇通往 CTRL-00 的红门就能打开了！快连线 guy 确认逃生路线吧！" },
			]
	return []

static func for_finale(finale_phase: String) -> Array[Dictionary]:
	if finale_phase == "SACRIFICE_ANIM":
		return [
			{ "speaker": "Lian", "text": "呜哇——！？小黑怎么这么快就愈合了！！" },
			{ "speaker": "小车", "text": "休想碰 lian 一根汗毛！！这一击本尊替你挡下了！！" },
			{ "speaker": "小车", "text": "别回头！！便携终端里已经写入 Lv.3 红门权限，快去 CAM-02 穿过红门进 CTRL-00！本尊来拖住它！！" },
			{ "speaker": "Lian", "text": "小车……！！对不起……我一定会找到 guy 来救你的！！" },
		]
	elif finale_phase == "TRUE_END_HOSPITAL":
		return [
			{ "speaker": "护士", "text": "醒啦？刚才监测到你的脑波波动有点大，又梦到那个监控室了吗？" },
			{ "speaker": "护士", "text": "别担心，按时吃药就会好起来的。来，这是今天的 VIGIL 胶囊，配着温水咽下去吧。" },
			{ "speaker": "（你吞下胶囊，喝了一口温水……）", "text": "世界在暖白的光晕里缓缓安静下来，像一面无边无际的镜子……" },
		]
	return []
