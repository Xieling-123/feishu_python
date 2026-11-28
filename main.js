import { bitable } from '@lark-base-open/js-sdk';

// 1. 构建界面：全明亮主题（代码编辑器 + 运行按钮 + 控制台输出）
document.body.innerHTML = `
  <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; padding: 14px; background: #f5f6f7; min-height: 100vh; box-sizing: border-box;">
    <div style="background: #ffffff; border-radius: 8px; padding: 14px; box-shadow: 0 1px 4px rgba(0,0,0,0.06); border: 1px solid #e5e6eb;">
      <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 10px;">
        <span style="font-size: 15px; font-weight: 600; color: #1f2329;">🐍 飞书多维表格 Python 运行器</span>
        <button id="runBtn" disabled style="background: #c9cdd4; color: #ffffff; border: none; border-radius: 5px; padding: 6px 14px; font-size: 12px; font-weight: 500; cursor: not-allowed; transition: background 0.2s;">⏳ 正在加载 Python 内核...</button>
      </div>

      <div style="font-size: 12px; color: #646a73; background: #f2f3f5; padding: 6px 10px; border-radius: 4px; margin-bottom: 10px;">
        内置快捷函数：<code style="color: #165dff; background: #e8f3ff; padding: 1px 4px; border-radius: 3px;">get_rows()</code> 读取全表 | 
        <code style="color: #165dff; background: #e8f3ff; padding: 1px 4px; border-radius: 3px;">add_row({"列名": 值})</code> 新增行 | 
        <code style="color: #165dff; background: #e8f3ff; padding: 1px 4px; border-radius: 3px;">update_cell(行ID, "列名", 值)</code> 修改单元格
      </div>

      <textarea id="pyCode" spellcheck="false" style="width: 100%; height: 220px; font-family: Consolas, Monaco, 'Courier New', monospace; font-size: 13px; line-height: 1.6; padding: 12px; border: 1px solid #dcdfe6; border-radius: 6px; background: #fafbfc; color: #1f2329; box-sizing: border-box; resize: vertical; outline: none;"># 示例：读取左侧多维表格数据并自动计算写入
rows = await get_rows()
print(f"成功读取到 {len(rows)} 行数据：")

for r in rows:
    print(r)

# 演示自动新增一行数据到左侧表格
# await add_row({"任务名称": "Python自动生成的任务", "进度": 88})
print("✅ Python 执行完毕！")</textarea>

      <div style="margin-top: 12px; font-size: 12px; font-weight: 600; color: #1f2329;">控制台输出 (Stdout)：</div>
      <pre id="output" style="margin-top: 6px; padding: 10px 12px; background: #f7f8fa; border: 1px solid #e5e6eb; border-radius: 6px; font-family: Consolas, monospace; font-size: 12px; line-height: 1.5; color: #4e5969; min-height: 100px; max-height: 240px; overflow-y: auto; white-space: pre-wrap;">等待内核初始化...</pre>
    </div>
  </div>
`;

const runBtn = document.getElementById('runBtn');
const pyCodeEl = document.getElementById('pyCode');
const outputEl = document.getElementById('output');

// 2. 封装供 Python 调用的飞书多维表格操作桥接函数
const feishuBridge = {
    async get_rows() {
        const table = await bitable.base.getActiveTable();
        const fields = await table.getFieldMetaList();
        const recordIds = await table.getRecordIdList();
        const result = [];

        for (const id of recordIds) {
            const rowObj = { _id: id };
            for (const f of fields) {
                rowObj[f.name] = await table.getCellString(f.id, id);
            }
            result.push(rowObj);
        }
        return JSON.stringify(result);
    },

    async add_row(jsonStr) {
        const data = JSON.parse(jsonStr);
        const table = await bitable.base.getActiveTable();
        const fields = await table.getFieldMetaList();
        const fieldsPayload = {};

        for (const [colName, val] of Object.entries(data)) {
            const f = fields.find(item => item.name === colName);
            if (f) fieldsPayload[f.id] = val;
        }
        await table.addRecords([{ fields: fieldsPayload }]);
        return "新增成功";
    },

    async update_cell(recordId, colName, value) {
        const table = await bitable.base.getActiveTable();
        const f = await table.getFieldByName(colName);
        await table.setCellValue(f.id, recordId, value);
        return "更新成功";
    }
};

// 3. 优化 Pyodide 加载逻辑（优先本地，兜底国内镜像）
let pyodideInstance = null;

const PYODIDE_CDNS = [
    "/pyodide/", // 1. 优先使用你服务器上的本地文件（极速且稳定）
    "https://registry.npmmirror.com/pyodide/v0.26.2/full/" // 2. 本地 404 时兜底阿里云镜像
];

function loadPyodideEngine(cdnIndex = 0) {
    if (cdnIndex >= PYODIDE_CDNS.length) {
        outputEl.style.color = '#f53f3f';
        outputEl.innerText = '❌ 所有 Pyodide 镜像节点均加载失败，请检查网络或服务器文件。';
        return;
    }

    const baseUrl = PYODIDE_CDNS[cdnIndex];
    outputEl.style.color = '#4e5969';

    // 动态提示当前加载源
    outputEl.innerText = cdnIndex === 0
        ? '⏳ 正在从您的服务器加载 Python 内核（首次加载较慢，请稍候）...'
        : '⏳ 本地加载失败，正在切换到备用国内节点...';

    // 清除之前失败的 script 标签（如果有）
    const oldScript = document.getElementById('pyodide-script');
    if (oldScript) oldScript.remove();

    const script = document.createElement('script');
    script.id = 'pyodide-script';
    script.src = `${baseUrl}pyodide.js`;

    script.onload = async () => {
        try {
            outputEl.innerText = '⏳ 脚本加载完成，正在初始化 Python 运行环境...';
            // 强制指定 indexURL，确保 wasm 和标准库也从同一目录加载
            pyodideInstance = await window.loadPyodide({ indexURL: baseUrl });

            // 把 JS 桥接函数挂载到全局，并在 Python 中封装成原生 async 函数
            window._feishuBridge = feishuBridge;
            await pyodideInstance.runPythonAsync(`
import json
import js

async def get_rows():
    raw = await js._feishuBridge.get_rows()
    return json.loads(raw)

async def add_row(data_dict):
    return await js._feishuBridge.add_row(json.dumps(data_dict, ensure_ascii=False))

async def update_cell(record_id, col_name, value):
    return await js._feishuBridge.update_cell(record_id, col_name, value)
            `);

            runBtn.disabled = false;
            runBtn.style.background = '#00b42a';
            runBtn.style.cursor = 'pointer';
            runBtn.innerText = '▶ 运行 Python';
            outputEl.style.color = '#00b42a';
            outputEl.innerText = '✅ Python 环境就绪！点击右上角「▶ 运行 Python」执行代码。';
        } catch (err) {
            outputEl.style.color = '#f53f3f';
            outputEl.innerText = '❌ Python 内核初始化失败：' + err.message;
        }
    };

    script.onerror = () => {
        // 如果加载失败（比如服务器上没传文件），自动尝试下一个索引
        loadPyodideEngine(cdnIndex + 1);
    };

    document.head.appendChild(script);
}

// 4. 绑定运行按钮，捕获 Python 的 print() 输出
runBtn.addEventListener('click', async () => {
    if (!pyodideInstance) return;
    outputEl.style.color = '#4e5969';
    outputEl.innerText = '⏳ 正在执行 Python 脚本...\n';

    try {
        // 重定向 stdout 和 stderr
        await pyodideInstance.runPythonAsync(`
import sys, io
sys.stdout = io.StringIO()
sys.stderr = sys.stdout
        `);

        // 执行用户代码
        await pyodideInstance.runPythonAsync(pyCodeEl.value);

        // 获取打印输出
        const stdout = await pyodideInstance.runPythonAsync('sys.stdout.getvalue()');
        outputEl.style.color = '#1f2329';
        outputEl.innerText = stdout || '（执行完成，无控制台输出）';
    } catch (err) {
        outputEl.style.color = '#f53f3f';
        outputEl.innerText = '❌ Python 报错：\n' + err.message;
    }
});

// 启动加载
loadPyodideEngine();