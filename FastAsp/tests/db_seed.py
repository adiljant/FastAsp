# -*- coding: utf-8 -*-
"""
FastAsp 演示库种子脚本：为 SQLite / MySQL / Access 建表并写入演示数据。

用法:
    python tests/db_seed.py --backend sqlite
    python tests/db_seed.py --backend mysql
    python tests/db_seed.py --backend access
    python tests/db_seed.py --backend all

MySQL 连接默认 127.0.0.1:3306 / root，可由环境变量覆盖；口令仅为本机本地测试使用。
Access：以模板 mdb 复制出 public/data/fastasp.mdb 后建表（pyodbc + ACE 驱动）；
       模板路径可用环境变量 FASTASP_ACCESS_TEMPLATE 指定。
SQLite：public/data/fastasp.db（内置 sqlite3，无需外部驱动）。
"""
import argparse
import os
import shutil
import sqlite3
import sys
import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = os.path.join(ROOT, "public", "data")
SQLITE_PATH = os.path.join(DATA_DIR, "fastasp.db")
ACCESS_PATH = os.path.join(DATA_DIR, "fastasp.mdb")
ACCESS_TEMPLATE = os.environ.get(
    "FASTASP_ACCESS_TEMPLATE",
    r"E:\aspcode\MoAspEnginer V3.1.1.419\Public\Data\GBqcBsFizy.mdb")

MYSQL_HOST = os.environ.get("FASTASP_MYSQL_HOST", "127.0.0.1")
MYSQL_PORT = int(os.environ.get("FASTASP_MYSQL_PORT", "3306"))
MYSQL_USER = os.environ.get("FASTASP_MYSQL_USER", "root")
MYSQL_PASSWORD = os.environ.get("FASTASP_MYSQL_PASSWORD", "")
MYSQL_DB = os.environ.get("FASTASP_MYSQL_DB", "fastasp")

USERS = [
    ("阿地江", "adiljan@example.com", "https://example.com/u1", "admin", 1),
    ("阿米乃", "aminai@example.com", "https://example.com/u2", "editor", 1),
    ("王磊", "wanglei@example.com", "", "user", 1),
    ("李娜", "lina@example.com", "https://example.com/u4", "user", 1),
    ("赵强", "zhaoqiang@example.com", "", "user", 1),
    ("古丽", "guli@example.com", "https://example.com/u6", "editor", 1),
    ("陈明", "chenming@example.com", "", "user", 1),
    ("刘洋", "liuyang@example.com", "https://example.com/u8", "user", 1),
    ("杨伟", "yangwei@example.com", "", "user", 1),
    ("周敏", "zhoumin@example.com", "https://example.com/u10", "user", 1),
    ("吴桐", "wutong@example.com", "", "guest", 0),
    ("郑爽", "zhengshuang@example.com", "https://example.com/u12", "user", 1),
]

ARTICLES = [
    ("FastAsp 路由机制详解", "PATH_INFO / 重写 / 查询参数三种路由方式。", "框架按单入口多应用解析路径首段为应用，其余段为控制器/动作/参数。", 1),
    ("Request 与 Response 封装", "参数读取、JSON 响应、跳转、Cookie 与下载。", "Request 统一读取 QueryString/Form，Response 提供 write/json/redirect/download。", 1),
    ("上传类 multipart 解析", "Adodb.Stream 二进制流解析与文件保存策略。", "按 boundary 切分请求体，提取字段与文件，校验扩展名与大小后落盘。", 1),
    ("表单验证规则一览", "required / email / int / min / max / regex / same。", "独立验证器按场景校验，支持 CSRF 与验证码规则。", 1),
    ("查询构造器链式操作", "where / field / order / limit / page / join / 聚合。", "链式方法生成 SQL，支持 MySQL LIMIT、SQLite LIMIT、Access TOP 三种方言。", 1),
    ("Session 与 Cookie 助手", "session(key) 读、session(key,val) 写、对象批量写。", "文件型驱动落盘，native 驱动走内建会话。", 1),
    ("视图布局与区块", "layout / section / part 子模板复用。", "布局默认关闭，可在控制器或模板中启用母版。", 1),
    ("访问权限 Access", "登录态 / 用户组 / 权限规则 / IP 白名单。", "权限可配置在 groups，也可从数据库用户组表读取。", 1),
    ("加密模块 Hash", "md5 / password_hash / password_verify。", "口令哈希与校验助手，避免明文存储。", 1),
    ("缓存驱动", "file 文件型 / memory 内存型。", "模型查询可挂 cache(ttl)，按 SQL 指纹缓存结果。", 1),
    ("日期扩展 FastDate", "格式化、差值、时间戳转换助手。", "全局注入控制器与视图上下文。", 1),
    ("字符串与数组扩展", "trim / substr / explode / implode / str_replace 等。", "FastStr / FastArr 全局可用。", 1),
]


def _now():
    return datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")


def seed_sqlite():
    os.makedirs(DATA_DIR, exist_ok=True)
    if os.path.exists(SQLITE_PATH):
        os.remove(SQLITE_PATH)
    conn = sqlite3.connect(SQLITE_PATH)
    cur = conn.cursor()
    cur.execute("""CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT, email TEXT, homepage TEXT, role TEXT,
        status INTEGER DEFAULT 1, created_at TEXT)""")
    cur.execute("""CREATE TABLE articles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT, summary TEXT, content TEXT,
        status INTEGER DEFAULT 1, created_at TEXT)""")
    cur.executemany(
        "INSERT INTO users (name,email,homepage,role,status,created_at) VALUES (?,?,?,?,?,?)",
        [(*u, _now()) for u in USERS])
    cur.executemany(
        "INSERT INTO articles (title,summary,content,status,created_at) VALUES (?,?,?,?,?)",
        [(*a, _now()) for a in ARTICLES])
    conn.commit()
    print("[sqlite] users=%d articles=%d -> %s" % (
        cur.execute("SELECT COUNT(*) FROM users").fetchone()[0],
        cur.execute("SELECT COUNT(*) FROM articles").fetchone()[0], SQLITE_PATH))
    conn.close()


def seed_mysql():
    import pymysql
    conn = pymysql.connect(host=MYSQL_HOST, port=MYSQL_PORT,
                           user=MYSQL_USER, password=MYSQL_PASSWORD, charset="utf8mb4")
    cur = conn.cursor()
    cur.execute("CREATE DATABASE IF NOT EXISTS %s DEFAULT CHARACTER SET utf8mb4" % MYSQL_DB)
    cur.execute("USE %s" % MYSQL_DB)
    cur.execute("DROP TABLE IF EXISTS articles")
    cur.execute("DROP TABLE IF EXISTS users")
    cur.execute("""CREATE TABLE users (
        id INT AUTO_INCREMENT PRIMARY KEY,
        name VARCHAR(50), email VARCHAR(120), homepage VARCHAR(200), role VARCHAR(20),
        status TINYINT DEFAULT 1, created_at DATETIME) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4""")
    cur.execute("""CREATE TABLE articles (
        id INT AUTO_INCREMENT PRIMARY KEY,
        title VARCHAR(150), summary TEXT, content TEXT,
        status TINYINT DEFAULT 1, created_at DATETIME) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4""")
    cur.executemany(
        "INSERT INTO users (name,email,homepage,role,status,created_at) VALUES (%s,%s,%s,%s,%s,%s)",
        [(*u, _now()) for u in USERS])
    cur.executemany(
        "INSERT INTO articles (title,summary,content,status,created_at) VALUES (%s,%s,%s,%s,%s)",
        [(*a, _now()) for a in ARTICLES])
    conn.commit()
    cur.execute("SELECT COUNT(*) FROM users"); nu = cur.fetchone()[0]
    cur.execute("SELECT COUNT(*) FROM articles"); na = cur.fetchone()[0]
    print("[mysql] db=%s users=%d articles=%d" % (MYSQL_DB, nu, na))
    cur.close(); conn.close()


def seed_access():
    import pyodbc
    os.makedirs(DATA_DIR, exist_ok=True)
    if not os.path.exists(ACCESS_TEMPLATE):
        raise SystemExit("Access 模板不存在: %s" % ACCESS_TEMPLATE)
    shutil.copyfile(ACCESS_TEMPLATE, ACCESS_PATH)
    cs = r"Driver={Microsoft Access Driver (*.mdb, *.accdb)};DBQ=" + ACCESS_PATH
    conn = pyodbc.connect(cs, autocommit=True)
    cur = conn.cursor()
    for t in ("articles", "users"):
        try:
            cur.execute("DROP TABLE [%s]" % t)
        except Exception:
            pass
    cur.execute("""CREATE TABLE users (
        id COUNTER PRIMARY KEY,
        name VARCHAR(50), email VARCHAR(120), homepage VARCHAR(200), role VARCHAR(20),
        status INTEGER, created_at DATETIME)""")
    cur.execute("""CREATE TABLE articles (
        id COUNTER PRIMARY KEY,
        title VARCHAR(150), summary LONGCHAR, content LONGCHAR,
        status INTEGER, created_at DATETIME)""")
    for u in USERS:
        cur.execute("INSERT INTO users (name,email,homepage,role,status,created_at) VALUES (?,?,?,?,?,?)",
                    *u, _now())
    for a in ARTICLES:
        cur.execute("INSERT INTO articles (title,summary,content,status,created_at) VALUES (?,?,?,?,?)",
                    *a, _now())
    nu = cur.execute("SELECT COUNT(*) FROM users").fetchone()[0]
    na = cur.execute("SELECT COUNT(*) FROM articles").fetchone()[0]
    print("[access] users=%d articles=%d -> %s" % (nu, na, ACCESS_PATH))
    cur.close(); conn.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--backend", choices=["sqlite", "mysql", "access", "all"], default="sqlite")
    args = ap.parse_args()
    if args.backend in ("sqlite", "all"):
        seed_sqlite()
    if args.backend in ("mysql", "all"):
        seed_mysql()
    if args.backend in ("access", "all"):
        seed_access()


if __name__ == "__main__":
    main()
