(() => {
	"use strict";

	const STORAGE_KEY = "focus-pond-lite-v1";
	const DURATION_OPTIONS = [30, 60];
	const TASK_LIMIT = 12;
	const TREE_MAX_LEVEL = 6;
	const FISH = [
		{ name: "小银鱼", rarity: "常见", length: "11 cm", color: "#b9d7d3", note: "在水面的第一束光里醒来。" },
		{ name: "橙尾鲫", rarity: "常见", length: "16 cm", color: "#e7a451", note: "看起来比你还懂慢慢地生活。" },
		{ name: "青苔鳟", rarity: "少见", length: "22 cm", color: "#6d9f76", note: "从水草深处带来一小片安静。" },
		{ name: "晚霞鲤", rarity: "少见", length: "28 cm", color: "#e47762", note: "鳞片像落日留在水上的余温。" },
		{ name: "月光鳅", rarity: "稀有", length: "19 cm", color: "#a7cbd3", note: "只在足够专注的时候靠近岸边。" },
		{ name: "金斑鱼", rarity: "稀有", length: "31 cm", color: "#e5c15a", note: "今天的小池塘，把最好的一条留给了你。" },
	];
	const TREE_STAGES = ["幼芽", "新叶", "小树", "舒展", "开花", "结果", "满枝"];
	const COLORS = {
		skyTop: "#b9dded",
		skyLow: "#e7dfb7",
		hillFar: "#88b69b",
		hillNear: "#5d8d72",
		water: "#4b9b9a",
		waterDeep: "#2f6f79",
		waterLight: "#83c4b7",
		glint: "#d5ead1",
		ink: "#21383b",
		woodDark: "#654737",
		wood: "#a8734f",
		woodLight: "#d39b64",
		bank: "#a98755",
		bankDark: "#5c553e",
		bankLight: "#c9a96a",
		skin: "#e9b48b",
		hair: "#24363d",
		shirt: "#d86250",
		hat: "#e8bd66",
		paper: "#f3e8ce",
		coral: "#d86250",
		mint: "#68a88c",
		mintDark: "#477b68",
		mintLight: "#d6e5c8",
	};

	const $ = (selector) => document.querySelector(selector);
	const pondCanvas = $("#pondCanvas");
	const pondContext = pondCanvas.getContext("2d");
	const treeCanvas = $("#treeCanvas");
	const treeContext = treeCanvas.getContext("2d");
	const catchCanvas = $("#catchFish");
	const catchContext = catchCanvas.getContext("2d");
	const castButton = $("#castButton");
	const durationButtons = [...document.querySelectorAll(".duration-button")];
	const taskForm = $("#taskForm");
	const taskInput = $("#taskInput");
	const taskList = $("#taskList");
	const pondView = $("#pondView");
	const tasksView = $("#tasksView");
	const pondTab = $("#pondTab");
	const tasksTab = $("#tasksTab");
	const catchOverlay = $("#catchOverlay");
	const announcer = $("#announcer");

	const state = {
		tasks: [],
		fishCount: 0,
		lastFish: null,
		focusSeconds: 60,
		focusEnd: 0,
		catchActive: false,
		catchFish: null,
		catchStartedAt: 0,
		mobileView: "pond",
		treePulse: 0,
	};

	let lastTimerValue = "";
	let catchRevealTimer = 0;
	let catchHideTimer = 0;

	loadState();
	setTodayLabel();
	renderTasks();
	renderFish();
	updateFocusUI();
	updateLayout();
	resizeCanvases();
	requestAnimationFrame(frame);

	taskForm.addEventListener("submit", (event) => {
		event.preventDefault();
		addTask(taskInput.value);
	});

	durationButtons.forEach((button) => {
		button.addEventListener("click", () => {
			if (isFocusRunning() || state.catchActive) return;
			state.focusSeconds = Number(button.dataset.seconds);
			saveState();
			updateFocusUI();
		});
	});

	castButton.addEventListener("click", startFocus);
	$("#collectButton").addEventListener("click", finishCatch);
	pondTab.addEventListener("click", () => setMobileView("pond"));
	tasksTab.addEventListener("click", () => setMobileView("tasks"));
	window.addEventListener("resize", () => {
		updateLayout();
		resizeCanvases();
	});
	window.setInterval(tickFocus, 250);

	if (state.focusEnd && state.focusEnd <= Date.now()) {
		state.focusEnd = 0;
		startCatch();
	}

	function loadState() {
		let saved = null;
		try {
			saved = JSON.parse(localStorage.getItem(STORAGE_KEY) || "null");
		} catch {
			saved = null;
		}

		const today = dateKey();
		if (saved && typeof saved === "object") {
			if (saved.date === today && Array.isArray(saved.tasks)) {
				state.tasks = saved.tasks.filter(isValidTask).slice(0, TASK_LIMIT);
			}
			state.fishCount = Math.max(0, Number(saved.fishCount) || 0);
			state.lastFish = saved.lastFish && typeof saved.lastFish === "object" ? saved.lastFish : null;
			state.focusSeconds = DURATION_OPTIONS.includes(Number(saved.focusSeconds)) ? Number(saved.focusSeconds) : 60;
			state.focusEnd = Number(saved.focusEnd) || 0;
			if (!saved.date || saved.date !== today) {
				state.tasks = [];
			}
		} else {
			state.tasks = [{
				id: newId(),
				text: "写下今天最重要的一件事",
				done: false,
			}];
		}
	}

	function saveState() {
		try {
			localStorage.setItem(STORAGE_KEY, JSON.stringify({
				date: dateKey(),
				tasks: state.tasks,
				fishCount: state.fishCount,
				lastFish: state.lastFish,
				focusSeconds: state.focusSeconds,
				focusEnd: state.focusEnd,
			}));
		} catch {
			// The game remains usable when browser storage is unavailable.
		}
	}

	function isValidTask(task) {
		return task && typeof task.id === "string" && typeof task.text === "string";
	}

	function newId() {
		return `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
	}

	function dateKey() {
		const date = new Date();
		return [
			date.getFullYear(),
			String(date.getMonth() + 1).padStart(2, "0"),
			String(date.getDate()).padStart(2, "0"),
		].join("-");
	}

	function setTodayLabel() {
		const date = new Date();
		const weekdays = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"];
		$("#todayLabel").textContent = `${date.getMonth() + 1}月${date.getDate()}日 · ${weekdays[date.getDay()]}`;
	}

	function addTask(rawText) {
		const text = rawText.trim();
		if (!text || state.tasks.length >= TASK_LIMIT) return;
		state.tasks.push({ id: newId(), text, done: false });
		taskInput.value = "";
		saveState();
		renderTasks();
		taskInput.focus();
		announce("已添加任务");
	}

	function toggleTask(id) {
		const task = state.tasks.find((item) => item.id === id);
		if (!task) return;
		task.done = !task.done;
		if (task.done) {
			state.treePulse = performance.now();
			announce("任务完成，小树长大了");
		}
		saveState();
		renderTasks();
	}

	function deleteTask(id) {
		state.tasks = state.tasks.filter((task) => task.id !== id);
		saveState();
		renderTasks();
		announce("任务已删除");
	}

	function renderTasks() {
		taskList.replaceChildren();
		const completed = state.tasks.filter((task) => task.done).length;
		$("#taskProgress").textContent = `完成了 ${completed} / ${state.tasks.length} 件小事`;
		$("#treeStage").textContent = `小树 · ${TREE_STAGES[Math.min(completed, TREE_MAX_LEVEL)]}`;

		if (state.tasks.length === 0) {
			const empty = document.createElement("div");
			empty.className = "empty-tasks";
			empty.textContent = "今天还没有任务。先写下一件很小、很容易开始的事。";
			taskList.append(empty);
			return;
		}

		state.tasks.forEach((task) => {
			const row = document.createElement("div");
			row.className = `task-row${task.done ? " done" : ""}`;

			const check = document.createElement("button");
			check.type = "button";
			check.className = `task-check${task.done ? " done" : ""}`;
			check.setAttribute("aria-label", task.done ? `取消完成：${task.text}` : `完成任务：${task.text}`);
			check.setAttribute("aria-pressed", String(task.done));
			check.textContent = task.done ? "✓" : "";
			check.addEventListener("click", () => toggleTask(task.id));

			const text = document.createElement("span");
			text.className = "task-text";
			text.textContent = task.text;

			const remove = document.createElement("button");
			remove.type = "button";
			remove.className = "task-delete";
			remove.setAttribute("aria-label", `删除任务：${task.text}`);
			remove.textContent = "×";
			remove.addEventListener("click", () => deleteTask(task.id));

			row.append(check, text, remove);
			taskList.append(row);
		});
	}

	function isFocusRunning() {
		return state.focusEnd > Date.now();
	}

	function startFocus() {
		if (isFocusRunning() || state.catchActive) return;
		state.focusEnd = Date.now() + state.focusSeconds * 1000;
		saveState();
		updateFocusUI();
		announce("开始专注");
	}

	function updateFocusUI() {
		const running = isFocusRunning();
		durationButtons.forEach((button) => {
			const selected = Number(button.dataset.seconds) === state.focusSeconds;
			button.classList.toggle("active", selected);
			button.setAttribute("aria-pressed", String(selected));
			button.disabled = running || state.catchActive;
		});

		if (state.catchActive) {
			$("#focusStatus").textContent = "水面有动静，等它咬稳…";
			setTimer("上鱼中");
			castButton.textContent = "正在上鱼";
			castButton.disabled = true;
			return;
		}

		if (running) {
			const seconds = Math.max(0, Math.ceil((state.focusEnd - Date.now()) / 1000));
			$("#focusStatus").textContent = "正在专注 · 把这一小段时间留给当下";
			setTimer(formatSeconds(seconds));
			castButton.textContent = `专注中 · ${durationLabel(state.focusSeconds)}`;
			castButton.disabled = true;
			return;
		}

		$("#focusStatus").textContent = "等一条鱼，也等一段安静";
		setTimer(formatSeconds(state.focusSeconds));
		castButton.textContent = "甩杆 · 开始专注";
		castButton.disabled = false;
	}

	function setTimer(value) {
		if (value === lastTimerValue) return;
		lastTimerValue = value;
		$("#focusTimer").textContent = value;
	}

	function durationLabel(seconds) {
		return seconds === 30 ? "30秒" : "1分钟";
	}

	function formatSeconds(total) {
		const seconds = Math.max(0, Math.floor(total));
		return `${String(Math.floor(seconds / 60)).padStart(2, "0")}:${String(seconds % 60).padStart(2, "0")}`;
	}

	function startCatch() {
		if (state.catchActive) return;
		state.focusEnd = 0;
		state.catchActive = true;
		state.catchFish = pickFish();
		state.catchStartedAt = performance.now();
		state.fishCount += 1;
		state.lastFish = state.catchFish;
		saveState();
		updateFocusUI();
		renderFish();
		drawCatchFish(state.catchFish.color);
		clearTimeout(catchRevealTimer);
		clearTimeout(catchHideTimer);
		catchRevealTimer = window.setTimeout(showCatchOverlay, 720);
		catchHideTimer = window.setTimeout(finishCatch, 6500);
		announce(`钓到${state.catchFish.name}`);
	}

	function showCatchOverlay() {
		if (!state.catchActive || !state.catchFish) return;
		$("#catchName").textContent = state.catchFish.name;
		$("#catchMeta").textContent = `${state.catchFish.rarity} · ${state.catchFish.length}`;
		$("#catchNote").textContent = state.catchFish.note;
		catchOverlay.hidden = false;
		$("#collectButton").focus({ preventScroll: true });
	}

	function finishCatch() {
		if (!state.catchActive) return;
		clearTimeout(catchRevealTimer);
		clearTimeout(catchHideTimer);
		state.catchActive = false;
		catchOverlay.hidden = true;
		updateFocusUI();
	}

	function pickFish() {
		const roll = Math.random();
		let index = 0;
		if (roll < 0.38) index = 0;
		else if (roll < 0.63) index = 1;
		else if (roll < 0.79) index = 2;
		else if (roll < 0.9) index = 3;
		else if (roll < 0.97) index = 4;
		else index = 5;
		return { ...FISH[index] };
	}

	function renderFish() {
		$("#fishCount").textContent = state.fishCount;
		$("#pondFishCount").textContent = state.fishCount;
		$("#lastFish").textContent = state.lastFish ? `最近：${state.lastFish.name}` : "最近：还没有鱼获";
	}

	function setMobileView(view) {
		state.mobileView = view;
		document.body.dataset.view = view;
		pondTab.classList.toggle("active", view === "pond");
		tasksTab.classList.toggle("active", view === "tasks");
		pondTab.setAttribute("aria-selected", String(view === "pond"));
		tasksTab.setAttribute("aria-selected", String(view === "tasks"));
		updateLayout();
		requestAnimationFrame(resizeCanvases);
	}

	function updateLayout() {
		if (window.innerWidth <= 760) {
			document.body.dataset.view = state.mobileView;
		} else {
			document.body.dataset.view = "desktop";
		}
	}

	function resizeCanvases() {
		resizeCanvas(pondCanvas);
		resizeCanvas(treeCanvas);
	}

	function resizeCanvas(canvas) {
		const rect = canvas.getBoundingClientRect();
		const dpr = Math.min(window.devicePixelRatio || 1, 2);
		const width = Math.max(1, Math.round(rect.width * dpr));
		const height = Math.max(1, Math.round(rect.height * dpr));
		if (canvas.width !== width || canvas.height !== height) {
			canvas.width = width;
			canvas.height = height;
		}
	}

	function frame(now) {
		drawPond(now / 1000, isFocusRunning());
		drawTree(now);
		requestAnimationFrame(frame);
	}

	function tickFocus() {
		if (state.catchActive) return;
		if (!state.focusEnd) {
			updateFocusUI();
			return;
		}
		if (state.focusEnd <= Date.now()) {
			startCatch();
			return;
		}
		if (!isFocusRunning()) {
			updateFocusUI();
			return;
		}
		const remaining = Math.max(0, Math.ceil((state.focusEnd - Date.now()) / 1000));
		setTimer(formatSeconds(remaining));
	}

	function prepareCanvas(canvas, context) {
		const dpr = Math.min(window.devicePixelRatio || 1, 2);
		context.setTransform(dpr, 0, 0, dpr, 0, 0);
		context.imageSmoothingEnabled = false;
		return { width: canvas.width / dpr, height: canvas.height / dpr };
	}

	function fillRect(context, x, y, width, height, color) {
		context.fillStyle = color;
		context.fillRect(Math.round(x), Math.round(y), Math.max(1, Math.round(width)), Math.max(1, Math.round(height)));
	}

	function drawPond(time, running) {
		const { width: w, height: h } = prepareCanvas(pondCanvas, pondContext);
		if (w < 2 || h < 2) return;
		const ctx = pondContext;
		const bands = 8;
		for (let i = 0; i < bands; i++) {
			const mix = i / (bands - 1);
			fillRect(ctx, 0, (h * 0.48 * i) / bands, w, (h * 0.48) / bands + 1, mixColor(COLORS.skyTop, COLORS.skyLow, mix));
		}

		drawSun(ctx, w * 0.82, h * 0.16);
		drawClouds(ctx, w, h, time);
		drawHills(ctx, w, h);
		drawWater(ctx, w, h, time);
		drawPondFish(ctx, w, h, time);
		drawBank(ctx, w, h);
		drawDockAndAngler(ctx, w, h, time, running);
		drawForeground(ctx, w, h, time);
		drawCatchAnimation(ctx, w, h, time);
		ctx.strokeStyle = COLORS.ink;
		ctx.lineWidth = 3;
		ctx.strokeRect(1.5, 1.5, w - 3, h - 3);
	}

	function drawSun(ctx, cx, cy) {
		const rows = [["#f0cf7a", 32], ["#f0cf7a", 42], ["#f3d985", 48], ["#f5e3a2", 44], ["#f5e3a2", 32], ["#e7d28d", 20]];
		rows.forEach(([color, width], index) => fillRect(ctx, cx - width / 2, cy - 20 + index * 7, width, 7, color));
	}

	function drawClouds(ctx, w, h, time) {
		const drift = (time * 4) % (w + 180);
		cloud(ctx, drift - 120, h * 0.13, 0.8);
		cloud(ctx, w * 0.43 - drift * 0.18, h * 0.22, 0.62);
	}

	function cloud(ctx, x, y, scale) {
		fillRect(ctx, x, y + 10 * scale, 78 * scale, 13 * scale, "#d8ddc6");
		fillRect(ctx, x + 8 * scale, y + 2 * scale, 58 * scale, 17 * scale, "#f4edd7");
		fillRect(ctx, x + 24 * scale, y - 7 * scale, 28 * scale, 16 * scale, "#f4edd7");
		fillRect(ctx, x + 57 * scale, y + 7 * scale, 24 * scale, 10 * scale, "#f4edd7");
		fillRect(ctx, x + 14 * scale, y + 16 * scale, 55 * scale, 4 * scale, "#e8e4cf");
	}

	function drawHills(ctx, w, h) {
		const horizon = h * 0.46;
		ctx.fillStyle = COLORS.hillFar;
		ctx.beginPath();
		ctx.moveTo(0, horizon);
		ctx.lineTo(0, horizon - 52);
		ctx.lineTo(w * 0.1, horizon - 80);
		ctx.lineTo(w * 0.21, horizon - 45);
		ctx.lineTo(w * 0.35, horizon - 67);
		ctx.lineTo(w * 0.5, horizon - 37);
		ctx.lineTo(w * 0.63, horizon - 60);
		ctx.lineTo(w * 0.8, horizon - 32);
		ctx.lineTo(w, horizon - 50);
		ctx.lineTo(w, horizon);
		ctx.closePath();
		ctx.fill();

		ctx.fillStyle = COLORS.hillNear;
		ctx.beginPath();
		ctx.moveTo(0, horizon + 2);
		ctx.lineTo(0, horizon - 17);
		ctx.lineTo(w * 0.14, horizon - 38);
		ctx.lineTo(w * 0.29, horizon - 12);
		ctx.lineTo(w * 0.45, horizon - 30);
		ctx.lineTo(w * 0.61, horizon - 8);
		ctx.lineTo(w * 0.78, horizon - 28);
		ctx.lineTo(w, horizon - 14);
		ctx.lineTo(w, horizon + 2);
		ctx.closePath();
		ctx.fill();
	}

	function drawWater(ctx, w, h, time) {
		const top = Math.floor(h * 0.45);
		for (let band = 0; band < 8; band++) {
			const y = top + ((h - top) * band) / 8;
			fillRect(ctx, 0, y, w, (h - top) / 8 + 2, mixColor(COLORS.water, COLORS.waterDeep, band / 10));
		}

		for (let row = 0; row < 9; row++) {
			const y = top + 12 + row * 30;
			const offset = (time * (7 + row)) % 54;
			for (let x = -60; x < w + 60; x += 54) {
				fillRect(ctx, x + offset, y + Math.sin(time * 1.3 + row + x * 0.02) * 3, 12 + ((x + row * 13) % 18), 2, "rgba(133,191,178,0.42)");
			}
		}
	}

	function drawPondFish(ctx, w, h, time) {
		for (let index = 0; index < 3; index++) {
			const direction = index === 1 ? -1 : 1;
			const travel = (time * (10 + index * 3) * direction + index * 110 + 1000) % (w + 120);
			const x = direction > 0 ? travel - 60 : w + 60 - travel;
			const y = h * 0.55 + index * 34 + Math.sin(time * 0.9 + index) * 5;
			drawFishShape(ctx, x, y, direction, "rgba(52,107,112,0.32)", 0.7);
		}
	}

	function drawFishShape(ctx, x, y, direction, color, scale = 1) {
		ctx.save();
		ctx.translate(x, y);
		ctx.scale(direction * scale, scale);
		fillRect(ctx, -8, -3, 15, 6, color);
		fillRect(ctx, 5, -5, 4, 10, color);
		ctx.fillStyle = color;
		ctx.beginPath();
		ctx.moveTo(-8, 0);
		ctx.lineTo(-16, -6);
		ctx.lineTo(-16, 6);
		ctx.closePath();
		ctx.fill();
		fillRect(ctx, 4, -2, 2, 2, "rgba(235,239,220,0.7)");
		ctx.restore();
	}

	function drawBank(ctx, w, h) {
		ctx.fillStyle = COLORS.bank;
		ctx.beginPath();
		ctx.moveTo(0, h * 0.42);
		ctx.lineTo(w * 0.12, h * 0.43);
		ctx.lineTo(w * 0.22, h * 0.48);
		ctx.lineTo(w * 0.17, h * 0.57);
		ctx.lineTo(w * 0.07, h * 0.6);
		ctx.lineTo(0, h * 0.57);
		ctx.closePath();
		ctx.fill();
		fillRect(ctx, 0, h * 0.57, w * 0.08, h * 0.43, COLORS.bankDark);
		fillRect(ctx, w * 0.08, h * 0.6, w * 0.1, h * 0.4, COLORS.bank);
		fillRect(ctx, w * 0.17, h * 0.64, w * 0.13, h * 0.36, COLORS.bankDark);
		for (let index = 0; index < 7; index++) {
			const x = w * (0.02 + index * 0.026);
			const y = h * (0.41 + (index * 3 % 4) * 0.008);
			fillRect(ctx, x, y - 10, 2, 11, COLORS.hillNear);
			fillRect(ctx, x + 2, y - 7, 2, 8, COLORS.hillFar);
		}
	}

	function drawDockAndAngler(ctx, w, h, time, running) {
		const dockY = h * 0.66;
		const left = w * 0.38;
		const right = w * 0.66;
		fillRect(ctx, left - 8, dockY + 12, 9, h * 0.16, COLORS.woodDark);
		fillRect(ctx, right - 8, dockY + 14, 9, h * 0.14, COLORS.woodDark);
		fillRect(ctx, left, dockY, right - left, 15, COLORS.wood);
		fillRect(ctx, left, dockY, right - left, 4, COLORS.woodLight);
		fillRect(ctx, left + 4, dockY + 19, right - left - 8, 8, COLORS.woodDark);

		const seatX = w * 0.47;
		const scale = Math.max(0.82, Math.min(1.25, Math.min(w / 640, h / 560)));
		fillRect(ctx, seatX - 14 * scale, dockY - 2 * scale, 37 * scale, 5 * scale, COLORS.ink);
		fillRect(ctx, seatX - 9 * scale, dockY - 15 * scale, 9 * scale, 17 * scale, "#3f5960");
		fillRect(ctx, seatX + 9 * scale, dockY - 14 * scale, 8 * scale, 16 * scale, "#3f5960");
		fillRect(ctx, seatX - 11 * scale, dockY - 37 * scale, 24 * scale, 35 * scale, COLORS.shirt);
		fillRect(ctx, seatX + 16 * scale, dockY - 25 * scale, 16 * scale, 6 * scale, COLORS.shirt);
		fillRect(ctx, seatX + 29 * scale, dockY - 23 * scale, 7 * scale, 6 * scale, COLORS.skin);
		fillRect(ctx, seatX - 7 * scale, dockY - 55 * scale, 18 * scale, 18 * scale, COLORS.skin);
		fillRect(ctx, seatX - 8 * scale, dockY - 55 * scale, 20 * scale, 6 * scale, COLORS.hair);
		fillRect(ctx, seatX - 15 * scale, dockY - 63 * scale, 38 * scale, 5 * scale, COLORS.hat);
		fillRect(ctx, seatX - 7 * scale, dockY - 69 * scale, 24 * scale, 7 * scale, COLORS.hat);
		fillRect(ctx, seatX + 4 * scale, dockY - 47 * scale, 3 * scale, 3 * scale, COLORS.ink);

		const hand = { x: seatX + 30 * scale, y: dockY - 27 * scale };
		const tip = { x: seatX + 107 * scale, y: dockY - 73 * scale };
		ctx.strokeStyle = "#4b382f";
		ctx.lineWidth = Math.max(2, 2.2 * scale);
		ctx.beginPath();
		ctx.moveTo(hand.x, hand.y);
		ctx.lineTo(tip.x, tip.y);
		ctx.stroke();

		const bobber = {
			x: w * 0.8,
			y: h * 0.56 + Math.sin(time * (running ? 2.2 : 1.4)) * (running ? 2 : 1),
		};
		if (state.catchActive) {
			const elapsed = (performance.now() - state.catchStartedAt) / 1000;
			bobber.y += Math.sin(Math.min(Math.max(elapsed * 10, 0), Math.PI)) * 11;
		}
		ctx.strokeStyle = "rgba(217,232,212,0.9)";
		ctx.lineWidth = 1.35;
		ctx.beginPath();
		ctx.moveTo(tip.x, tip.y);
		ctx.lineTo((tip.x + bobber.x) / 2, tip.y + 13);
		ctx.lineTo(bobber.x, bobber.y);
		ctx.stroke();
		fillRect(ctx, bobber.x - 3, bobber.y - 7, 6, 7, "#efe9d7");
		fillRect(ctx, bobber.x - 3, bobber.y, 6, 7, "#d9584c");
		fillRect(ctx, bobber.x - 1, bobber.y - 9, 2, 3, COLORS.ink);
		fillRect(ctx, bobber.x - 13, bobber.y + 9, 26, 2, "rgba(219,242,214,0.36)");
	}

	function drawForeground(ctx, w, h, time) {
		for (let row = 0; row < 3; row++) {
			const y = h * (0.76 + row * 0.06);
			const offset = (time * (8 + row)) % 80;
			for (let x = -80; x < w; x += 80) {
				fillRect(ctx, x + offset, y + Math.sin(time + row) * 3, 36, 2, "rgba(174,209,194,0.28)");
			}
		}
		drawLilyPad(ctx, w * 0.23, h * 0.78, 22);
		drawLilyPad(ctx, w * 0.83, h * 0.79, 17, true);
	}

	function drawLilyPad(ctx, x, y, radius, flower = false) {
		fillRect(ctx, x - radius, y - radius * 0.35, radius * 2, radius * 0.7, "#5e9b68");
		fillRect(ctx, x - radius * 0.65, y - radius * 0.55, radius * 1.3, radius * 1.1, "#78b47c");
		if (flower) {
			fillRect(ctx, x - 2, y - 15, 4, 9, "#edf0d5");
			fillRect(ctx, x - 6, y - 20, 6, 6, "#f1d398");
			fillRect(ctx, x + 2, y - 18, 6, 5, "#f4ead5");
		}
	}

	function drawCatchAnimation(ctx, w, h, time) {
		if (!state.catchActive || !state.catchFish) return;
		const elapsed = (performance.now() - state.catchStartedAt) / 1000;
		if (elapsed > 2.7) return;
		const progress = Math.min(elapsed / 2.1, 1);
		const x = lerp(w * 0.8, w * 0.57, progress);
		const y = lerp(h * 0.56, h * 0.49, progress) - Math.sin(progress * Math.PI) * h * 0.22 + Math.sin(time * 12) * 2;
		ctx.save();
		ctx.translate(x, y);
		ctx.rotate(lerp(0.2, -0.65, progress));
		drawFishShape(ctx, 0, 0, 1, state.catchFish.color, 1.25);
		ctx.restore();
	}

	function drawCatchFish(color) {
		const ctx = catchContext;
		ctx.clearRect(0, 0, catchCanvas.width, catchCanvas.height);
		ctx.save();
		ctx.translate(60, 32);
		drawFishShape(ctx, 0, 0, 1, color, 1.8);
		ctx.restore();
	}

	function drawTree(now) {
		const { width: w, height: h } = prepareCanvas(treeCanvas, treeContext);
		if (w < 10 || h < 10) return;
		const ctx = treeContext;
		ctx.clearRect(0, 0, w, h);
		const completed = state.tasks.filter((task) => task.done).length;
		const level = Math.min(completed, TREE_MAX_LEVEL);
		const pulse = Math.max(0, 1 - (now - state.treePulse) / 420);
		const pop = 1 + Math.sin(pulse * Math.PI) * 0.1;
		const base = { x: w * 0.5, y: h * 0.87 };

		fillRect(ctx, w * 0.12, h * 0.82, w * 0.76, 3, "rgba(115,94,72,0.2)");
		fillRect(ctx, w * 0.2, h * 0.85, w * 0.6, h * 0.1, "#9b7e50");
		fillRect(ctx, w * 0.26, h * 0.85, w * 0.48, 4, "#c1a364");

		if (level === 0) {
			fillRect(ctx, base.x - 1, base.y - 18, 3, 18, "#67835b");
			fillRect(ctx, base.x - 8, base.y - 23, 8, 7, "#69a36f");
			fillRect(ctx, base.x + 3, base.y - 27, 8, 7, "#9bc47c");
			fillRect(ctx, base.x - 5, base.y - 3, 12, 3, "#6f5a3e");
			return;
		}

		const trunkHeight = (18 + level * 11) * pop;
		const trunkWidth = 5 + Math.floor(level / 2);
		const top = { x: base.x, y: base.y - trunkHeight };
		fillRect(ctx, base.x - trunkWidth / 2, top.y, trunkWidth, base.y - top.y, "#7b543b");
		fillRect(ctx, base.x - trunkWidth / 2, top.y, 2, base.y - top.y, "#a4734b");

		if (level >= 2) {
			ctx.strokeStyle = "#7b543b";
			ctx.lineWidth = Math.max(3, trunkWidth * 0.75);
			ctx.beginPath();
			ctx.moveTo(base.x, top.y + trunkHeight * 0.4);
			ctx.lineTo(base.x - 15, top.y + trunkHeight * 0.4 - 9);
			ctx.moveTo(base.x + 1, top.y + trunkHeight * 0.4 + 12);
			ctx.lineTo(base.x + 16, top.y + trunkHeight * 0.4 + 2);
			ctx.stroke();
		}

		const radius = (20 + level * 2.8) * pop;
		leafCluster(ctx, top.x - 13, top.y + 2, radius * 0.72, "#49735b");
		leafCluster(ctx, top.x + 14, top.y + 3, radius * 0.7, "#49735b");
		leafCluster(ctx, top.x, top.y - 8, radius * 0.82, "#69a36f");
		leafCluster(ctx, top.x - 17, top.y - 3, radius * 0.55, "#69a36f");
		leafCluster(ctx, top.x + 18, top.y - 4, radius * 0.52, "#69a36f");
		leafCluster(ctx, top.x - 5, top.y - 16, radius * 0.48, "#9bc47c");
		leafCluster(ctx, top.x + 8, top.y - 10, radius * 0.35, "#9bc47c");
	}

	function leafCluster(ctx, x, y, radius, color) {
		fillRect(ctx, x - radius, y - radius * 0.52, radius * 2, radius * 1.04, color);
		fillRect(ctx, x - radius * 0.58, y - radius, radius * 1.16, radius * 2, color);
		fillRect(ctx, x - radius * 0.38, y - radius * 0.68, radius * 0.76, radius * 1.36, color);
	}

	function announce(message) {
		announcer.textContent = "";
		requestAnimationFrame(() => {
			announcer.textContent = message;
		});
	}

	function mixColor(a, b, amount) {
		const aa = hexToRgb(a);
		const bb = hexToRgb(b);
		const mix = aa.map((value, index) => Math.round(value + (bb[index] - value) * amount));
		return `rgb(${mix[0]},${mix[1]},${mix[2]})`;
	}

	function hexToRgb(hex) {
		const value = Number.parseInt(hex.slice(1), 16);
		return [(value >> 16) & 255, (value >> 8) & 255, value & 255];
	}

	function lerp(a, b, amount) {
		return a + (b - a) * amount;
	}
})();
