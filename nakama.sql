--
-- PostgreSQL database dump
--

\restrict nakama

-- Dumped from database version 16.15
-- Dumped by pg_dump version 16.15

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- Name: diff_status; Type: TYPE; Schema: public; Owner: nakama
--

CREATE TYPE public.diff_status AS ENUM (
    'exacto',
    'tolerancia',
    'fuera'
);


ALTER TYPE public.diff_status OWNER TO nakama;

--
-- Name: order_status; Type: TYPE; Schema: public; Owner: nakama
--

CREATE TYPE public.order_status AS ENUM (
    'nuevo',
    'preparando',
    'listo',
    'en_envio',
    'entregado',
    'cancelado'
);


ALTER TYPE public.order_status OWNER TO nakama;

--
-- Name: pay_method; Type: TYPE; Schema: public; Owner: nakama
--

CREATE TYPE public.pay_method AS ENUM (
    'efectivo',
    'tarjeta',
    'transferencia',
    'qr'
);


ALTER TYPE public.pay_method OWNER TO nakama;

--
-- Name: pay_status; Type: TYPE; Schema: public; Owner: nakama
--

CREATE TYPE public.pay_status AS ENUM (
    'pagado',
    'pendiente'
);


ALTER TYPE public.pay_status OWNER TO nakama;

--
-- Name: user_role; Type: TYPE; Schema: public; Owner: nakama
--

CREATE TYPE public.user_role AS ENUM (
    'caja',
    'cocina',
    'admin'
);


ALTER TYPE public.user_role OWNER TO nakama;

--
-- Name: next_order_number(date); Type: FUNCTION; Schema: public; Owner: nakama
--

CREATE FUNCTION public.next_order_number(p_day date) RETURNS integer
    LANGUAGE sql
    AS $$
  SELECT COALESCE(MAX(number), 0) + 1 FROM orders WHERE business_day = p_day;
$$;


ALTER FUNCTION public.next_order_number(p_day date) OWNER TO nakama;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: achievements; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.achievements (
    shift_id uuid NOT NULL,
    achievement_id text NOT NULL,
    unlocked_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.achievements OWNER TO nakama;

--
-- Name: audit_log; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.audit_log (
    id bigint NOT NULL,
    at timestamp with time zone DEFAULT now() NOT NULL,
    user_id uuid,
    entity text NOT NULL,
    entity_id text,
    action text NOT NULL,
    before jsonb,
    after jsonb,
    reason text
);


ALTER TABLE public.audit_log OWNER TO nakama;

--
-- Name: audit_log_id_seq; Type: SEQUENCE; Schema: public; Owner: nakama
--

CREATE SEQUENCE public.audit_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.audit_log_id_seq OWNER TO nakama;

--
-- Name: audit_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: nakama
--

ALTER SEQUENCE public.audit_log_id_seq OWNED BY public.audit_log.id;


--
-- Name: cash_counts; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.cash_counts (
    shift_id uuid NOT NULL,
    denomination integer NOT NULL,
    qty integer NOT NULL,
    CONSTRAINT cash_counts_qty_check CHECK ((qty >= 0))
);


ALTER TABLE public.cash_counts OWNER TO nakama;

--
-- Name: cash_moves; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.cash_moves (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    shift_id uuid NOT NULL,
    kind text NOT NULL,
    source text NOT NULL,
    amount integer NOT NULL,
    reason text NOT NULL,
    at timestamp with time zone DEFAULT now() NOT NULL,
    by_user uuid NOT NULL,
    CONSTRAINT cash_moves_amount_check CHECK ((amount > 0)),
    CONSTRAINT cash_moves_kind_check CHECK ((kind = ANY (ARRAY['salida'::text, 'pase'::text]))),
    CONSTRAINT cash_moves_source_check CHECK ((source = ANY (ARRAY['efectivo'::text, 'transferencia'::text])))
);


ALTER TABLE public.cash_moves OWNER TO nakama;

--
-- Name: categories; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.categories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    label text NOT NULL,
    icon text DEFAULT 'grid'::text NOT NULL,
    sort integer DEFAULT 0 NOT NULL,
    deleted_at timestamp with time zone
);


ALTER TABLE public.categories OWNER TO nakama;

--
-- Name: ingredients; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.ingredients (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    unit text NOT NULL,
    stock numeric(12,3) DEFAULT 0 NOT NULL,
    min numeric(12,3) DEFAULT 0 NOT NULL,
    cost integer DEFAULT 0 NOT NULL,
    deleted_at timestamp with time zone,
    CONSTRAINT ingredients_unit_check CHECK ((unit = ANY (ARRAY['kg'::text, 'u'::text, 'l'::text])))
);


ALTER TABLE public.ingredients OWNER TO nakama;

--
-- Name: menu_items; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.menu_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    category_id uuid NOT NULL,
    name text NOT NULL,
    price integer NOT NULL,
    prep_min integer DEFAULT 10 NOT NULL,
    stock integer,
    active boolean DEFAULT true NOT NULL,
    sort integer DEFAULT 0 NOT NULL,
    deleted_at timestamp with time zone,
    kitchen boolean DEFAULT true NOT NULL,
    cost integer,
    CONSTRAINT menu_items_cost_check CHECK ((cost >= 0)),
    CONSTRAINT menu_items_prep_min_check CHECK (((prep_min >= 1) AND (prep_min <= 120))),
    CONSTRAINT menu_items_price_check CHECK ((price > 0)),
    CONSTRAINT menu_items_stock_check CHECK ((stock >= 0))
);


ALTER TABLE public.menu_items OWNER TO nakama;

--
-- Name: order_events; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.order_events (
    id bigint NOT NULL,
    order_id uuid NOT NULL,
    from_status public.order_status,
    to_status public.order_status NOT NULL,
    at timestamp with time zone DEFAULT now() NOT NULL,
    by_user uuid
);


ALTER TABLE public.order_events OWNER TO nakama;

--
-- Name: order_events_id_seq; Type: SEQUENCE; Schema: public; Owner: nakama
--

CREATE SEQUENCE public.order_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.order_events_id_seq OWNER TO nakama;

--
-- Name: order_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: nakama
--

ALTER SEQUENCE public.order_events_id_seq OWNED BY public.order_events.id;


--
-- Name: order_lines; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.order_lines (
    id bigint NOT NULL,
    order_id uuid NOT NULL,
    menu_item_id uuid,
    name text NOT NULL,
    qty integer NOT NULL,
    note text DEFAULT ''::text NOT NULL,
    unit_price integer NOT NULL,
    unit_cost integer NOT NULL,
    prep_min integer NOT NULL,
    kitchen boolean DEFAULT true NOT NULL,
    components jsonb,
    CONSTRAINT order_lines_qty_check CHECK ((qty > 0))
);


ALTER TABLE public.order_lines OWNER TO nakama;

--
-- Name: order_lines_id_seq; Type: SEQUENCE; Schema: public; Owner: nakama
--

CREATE SEQUENCE public.order_lines_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.order_lines_id_seq OWNER TO nakama;

--
-- Name: order_lines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: nakama
--

ALTER SEQUENCE public.order_lines_id_seq OWNED BY public.order_lines.id;


--
-- Name: orders; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.orders (
    id uuid NOT NULL,
    shift_id uuid NOT NULL,
    business_day date NOT NULL,
    number integer NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid NOT NULL,
    status public.order_status DEFAULT 'nuevo'::public.order_status NOT NULL,
    pay_status public.pay_status NOT NULL,
    target_ms integer NOT NULL,
    started_at timestamp with time zone,
    ready_at timestamp with time zone,
    delivered_at timestamp with time zone,
    total integer NOT NULL,
    cost integer NOT NULL,
    cancelled_at timestamp with time zone,
    cancel_reason text,
    skip_kitchen boolean DEFAULT false NOT NULL,
    customer_name text DEFAULT ''::text NOT NULL,
    delivery boolean DEFAULT false NOT NULL
);


ALTER TABLE public.orders OWNER TO nakama;

--
-- Name: payments; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.payments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    order_id uuid NOT NULL,
    method public.pay_method NOT NULL,
    amount integer NOT NULL,
    given integer,
    change integer,
    at timestamp with time zone DEFAULT now() NOT NULL,
    by_user uuid NOT NULL
);


ALTER TABLE public.payments OWNER TO nakama;

--
-- Name: promo_lines; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.promo_lines (
    promo_id uuid NOT NULL,
    menu_item_id uuid NOT NULL,
    qty integer NOT NULL,
    CONSTRAINT promo_lines_check CHECK ((promo_id <> menu_item_id)),
    CONSTRAINT promo_lines_qty_check CHECK ((qty > 0))
);


ALTER TABLE public.promo_lines OWNER TO nakama;

--
-- Name: recipe_lines; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.recipe_lines (
    menu_item_id uuid NOT NULL,
    ingredient_id uuid NOT NULL,
    qty numeric(12,3) NOT NULL,
    CONSTRAINT recipe_lines_qty_check CHECK ((qty > (0)::numeric))
);


ALTER TABLE public.recipe_lines OWNER TO nakama;

--
-- Name: settings; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.settings (
    key text NOT NULL,
    value text NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_by uuid
);


ALTER TABLE public.settings OWNER TO nakama;

--
-- Name: shift_verifications; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.shift_verifications (
    shift_id uuid NOT NULL,
    method public.pay_method NOT NULL,
    at timestamp with time zone DEFAULT now() NOT NULL,
    by_user uuid NOT NULL
);


ALTER TABLE public.shift_verifications OWNER TO nakama;

--
-- Name: shifts; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.shifts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_day date NOT NULL,
    opened_by uuid NOT NULL,
    opened_at timestamp with time zone DEFAULT now() NOT NULL,
    opening_cash integer DEFAULT 0 NOT NULL,
    closed_by uuid,
    closed_at timestamp with time zone,
    counted_cash integer,
    expected_cash integer,
    diff integer,
    diff_status public.diff_status,
    close_note text
);


ALTER TABLE public.shifts OWNER TO nakama;

--
-- Name: users; Type: TABLE; Schema: public; Owner: nakama
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    username text NOT NULL,
    role public.user_role NOT NULL,
    password_hash text,
    pin_hash text,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.users OWNER TO nakama;

--
-- Name: audit_log id; Type: DEFAULT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.audit_log ALTER COLUMN id SET DEFAULT nextval('public.audit_log_id_seq'::regclass);


--
-- Name: order_events id; Type: DEFAULT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.order_events ALTER COLUMN id SET DEFAULT nextval('public.order_events_id_seq'::regclass);


--
-- Name: order_lines id; Type: DEFAULT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.order_lines ALTER COLUMN id SET DEFAULT nextval('public.order_lines_id_seq'::regclass);


--
-- Data for Name: achievements; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.achievements (shift_id, achievement_id, unlocked_at) FROM stdin;
\.


--
-- Data for Name: audit_log; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.audit_log (id, at, user_id, entity, entity_id, action, before, after, reason) FROM stdin;
1	2026-11-26 22:04:17.048318-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	457b8ddb-252c-4cfa-9844-f2d1bbd00cc6	abrir	\N	{"businessDay": "2026-11-26", "openingCash": 0}	\N
2	2026-11-26 22:04:26.76163-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	457b8ddb-252c-4cfa-9844-f2d1bbd00cc6	cerrar	\N	{"diff": 0, "status": "none", "counted": 0, "expected": 0}	\N
3	2026-11-26 22:05:29.956808-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	f566a69d-adcf-4e29-b35b-8793fc15ff79	abrir	\N	{"businessDay": "2026-11-26", "openingCash": 0}	\N
4	2026-11-26 22:05:37.110323-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	f566a69d-adcf-4e29-b35b-8793fc15ff79	cerrar	\N	{"diff": 0, "status": "none", "counted": 0, "expected": 0}	\N
5	2026-11-30 20:53:54.811923-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	97060c4b-c3da-4eb4-8b22-11df8bf0e925	borrar	\N	\N	\N
6	2026-11-30 20:54:05.164516-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-000000000001	borrar	\N	\N	\N
7	2026-11-30 20:54:06.738956-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-000000000009	borrar	\N	\N	\N
8	2026-11-30 20:54:09.073992-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0a096170-b4e6-40cd-9172-39cdb5a1e8c9	borrar	\N	\N	\N
9	2026-11-30 20:54:10.585418-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-000000000007	borrar	\N	\N	\N
10	2026-11-30 20:54:12.356622-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-00000000000a	borrar	\N	\N	\N
11	2026-11-30 20:54:14.219815-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-000000000008	borrar	\N	\N	\N
12	2026-11-30 20:54:15.68528-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-000000000002	borrar	\N	\N	\N
13	2026-11-30 20:54:17.545457-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-000000000003	borrar	\N	\N	\N
14	2026-11-30 20:54:19.004329-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-000000000004	borrar	\N	\N	\N
15	2026-11-30 20:54:20.388945-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-000000000005	borrar	\N	\N	\N
16	2026-11-30 20:54:21.8774-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	33333333-3333-4333-8333-000000000006	borrar	\N	\N	\N
17	2026-11-30 20:54:28.48953-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	d0c92ffa-ce66-458c-8adc-2857a898ae1b	borrar	\N	\N	\N
18	2026-11-30 20:54:35.958374-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-00000000000c	borrar	\N	\N	\N
19	2026-11-30 20:54:37.980243-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	51bd23ab-7ec9-4230-bd62-509d87b94742	borrar	\N	\N	\N
20	2026-11-30 20:54:39.497568-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-000000000002	borrar	\N	\N	\N
21	2026-11-30 20:54:40.618698-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-000000000006	borrar	\N	\N	\N
22	2026-11-30 20:54:41.96295-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-00000000000b	borrar	\N	\N	\N
23	2026-11-30 20:54:43.520855-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	4098113d-3605-4f1d-9102-fbd5f23a30d2	borrar	\N	\N	\N
24	2026-11-30 20:54:45.270072-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-000000000008	borrar	\N	\N	\N
25	2026-11-30 20:54:46.548436-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-000000000004	borrar	\N	\N	\N
26	2026-11-30 20:54:48.211854-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	afe21b1b-6484-45ba-9e05-52c27d099d6d	borrar	\N	\N	\N
27	2026-11-30 20:54:49.458137-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	fc488272-51db-48db-9c10-6db0ca0a3ef7	borrar	\N	\N	\N
28	2026-11-30 20:54:51.107805-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	6e3b019f-5f5c-4135-a018-a51e505ea4d3	borrar	\N	\N	\N
29	2026-11-30 20:54:52.605043-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-000000000001	borrar	\N	\N	\N
30	2026-11-30 20:54:54.164583-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-000000000007	borrar	\N	\N	\N
31	2026-11-30 20:54:55.628574-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-00000000000a	borrar	\N	\N	\N
32	2026-11-30 20:54:57.552909-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	0bb48bbb-8250-4a10-9764-4ab4ec23ef5a	borrar	\N	\N	\N
33	2026-11-30 20:54:59.077833-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-000000000003	borrar	\N	\N	\N
34	2026-11-30 20:55:00.500497-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	5a752f0c-eb5f-492d-bdae-14ad2961441a	borrar	\N	\N	\N
35	2026-11-30 20:55:01.742148-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-000000000009	borrar	\N	\N	\N
36	2026-11-30 20:55:03.098085-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	22222222-2222-4222-8222-000000000005	borrar	\N	\N	\N
37	2026-11-30 20:55:05.206676-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	514f194d-e1cb-4040-bff7-626239e1bde9	borrar	\N	\N	\N
38	2026-11-30 20:55:07.143151-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	66d61671-bada-4fbb-a492-a82d2e39d917	borrar	\N	\N	\N
39	2026-12-02 19:51:09.004854-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	a1613c39-3a4a-4cde-9dbc-f224fc425172	crear	\N	{"id": "a1613c39-3a4a-4cde-9dbc-f224fc425172", "min": 0.5, "cost": 6389, "name": "ketchup natura", "unit": "kg", "stock": 3}	\N
40	2026-12-02 19:52:18.253985-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	939ac18c-28bc-4c00-9894-6985739f55ab	crear	\N	{"id": "939ac18c-28bc-4c00-9894-6985739f55ab", "min": 0.5, "cost": 3073, "name": "Mostaza natura", "unit": "kg", "stock": 3}	\N
41	2026-12-02 20:09:34.544774-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	9f32fcc8-f1e1-4e22-890c-a653a9acdb5d	crear	\N	{"id": "9f32fcc8-f1e1-4e22-890c-a653a9acdb5d", "min": 0.1, "cost": 14329, "name": "Provenzal", "unit": "kg", "stock": 1}	\N
42	2026-12-02 20:10:01.02113-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	f128fbd4-4db4-4a5a-84eb-d7a3c07fbee5	crear	\N	{"id": "f128fbd4-4db4-4a5a-84eb-d7a3c07fbee5", "min": 0.1, "cost": 11548, "name": "Oregano", "unit": "kg", "stock": 1}	\N
43	2026-12-02 20:10:27.898683-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	555058e4-0934-4527-89ea-eca54bc46307	crear	\N	{"id": "555058e4-0934-4527-89ea-eca54bc46307", "min": 0.1, "cost": 10052, "name": "Pimenton Condimento", "unit": "kg", "stock": 1}	\N
44	2026-12-02 20:21:08.688677-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	d442a5bb-0225-4703-841f-55a158ddd7d1	crear	\N	{"id": "d442a5bb-0225-4703-841f-55a158ddd7d1", "min": 10, "cost": 3125, "name": "Imperial Golden", "unit": "l", "stock": 64}	\N
45	2026-12-02 20:38:05.697533-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	bbc3b0ae-d391-4f6f-b0b3-92f5cb5fb974	crear	\N	{"id": "bbc3b0ae-d391-4f6f-b0b3-92f5cb5fb974", "min": 2, "cost": 2950, "name": "Tomate Triturado", "unit": "kg", "stock": 8}	\N
46	2026-12-02 20:46:34.575496-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	a007403b-47c0-4fe6-980d-380386f54739	crear	\N	{"id": "a007403b-47c0-4fe6-980d-380386f54739", "min": 1, "cost": 1249, "name": "Azucar", "unit": "kg", "stock": 5}	\N
47	2026-12-02 20:50:45.227963-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	addf6991-d78f-4856-9e3c-403e6f8b43b0	crear	\N	{"id": "addf6991-d78f-4856-9e3c-403e6f8b43b0", "min": 2, "cost": 1549, "name": "Leche Entera", "unit": "l", "stock": 12}	\N
48	2026-12-02 20:51:27.456972-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b218fefb-9de7-4091-b930-66b91eb3cfaa	crear	\N	{"id": "b218fefb-9de7-4091-b930-66b91eb3cfaa", "min": 0.5, "cost": 545, "name": "Sal Fina", "unit": "kg", "stock": 4}	\N
49	2026-12-02 20:58:02.57116-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	c889950e-c3a8-48e6-8b46-680e841d21e5	crear	\N	{"id": "c889950e-c3a8-48e6-8b46-680e841d21e5", "min": 0.1, "cost": 11000, "name": "Manteca", "unit": "kg", "stock": 1}	\N
50	2026-12-02 20:58:32.360045-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	57fb9420-024f-495c-8d51-8c8a2fed74b5	crear	\N	{"id": "57fb9420-024f-495c-8d51-8c8a2fed74b5", "min": 2, "cost": 789, "name": "Sal Gruesa", "unit": "kg", "stock": 12}	\N
51	2026-12-03 13:19:09.127414-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	35a64e9b-02f9-4038-8f07-13f20cff2451	crear	\N	{"id": "35a64e9b-02f9-4038-8f07-13f20cff2451", "min": 50, "cost": 151, "name": "Aceitunas", "unit": "u", "stock": 240}	\N
52	2026-12-03 13:21:19.976327-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	6f370984-9c7b-4d22-81d1-68f34839e25d	crear	\N	{"id": "6f370984-9c7b-4d22-81d1-68f34839e25d", "min": 50, "cost": 90, "name": "bandeja para papas", "unit": "u", "stock": 200}	\N
53	2026-12-03 13:22:41.243442-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	8c9017b1-93b4-4696-b334-d2dc5ac9ede3	crear	\N	{"id": "8c9017b1-93b4-4696-b334-d2dc5ac9ede3", "min": 20, "cost": 67, "name": "Dips", "unit": "u", "stock": 96}	\N
54	2026-12-03 13:27:27.814587-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	8cc78a27-19c4-456f-a642-03aebccf6c49	crear	\N	{"id": "8cc78a27-19c4-456f-a642-03aebccf6c49", "min": 10, "cost": 64, "name": "Cono para papas", "unit": "u", "stock": 50}	\N
55	2026-12-03 13:28:46.299198-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	5a6c9051-cd58-4212-977e-72e9a45df542	crear	\N	{"id": "5a6c9051-cd58-4212-977e-72e9a45df542", "min": 0.1, "cost": 13632, "name": "Calabresa", "unit": "kg", "stock": 0.5}	\N
56	2026-12-03 13:29:20.746955-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	8a2f7b63-e1a7-40c3-8a97-ba003a78f7c5	crear	\N	{"id": "8a2f7b63-e1a7-40c3-8a97-ba003a78f7c5", "min": 0.1, "cost": 12080, "name": "Panceta", "unit": "kg", "stock": 0.5}	\N
57	2026-12-03 13:30:32.657096-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	eb7c4cf1-14aa-4919-abe9-0fcccfd58087	crear	\N	{"id": "eb7c4cf1-14aa-4919-abe9-0fcccfd58087", "min": 0.3, "cost": 11830, "name": "Cheddar", "unit": "kg", "stock": 1}	\N
58	2026-12-03 13:32:15.610718-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b4e212cb-1bb5-4d77-8bed-f0aa40369313	crear	\N	{"id": "b4e212cb-1bb5-4d77-8bed-f0aa40369313", "min": 1, "cost": 13685, "name": "Mozzarella", "unit": "kg", "stock": 3.5}	\N
59	2026-12-03 13:37:46.881753-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	4b2282dd-7af3-435f-90c9-26581b9cf2e7	crear	\N	{"id": "4b2282dd-7af3-435f-90c9-26581b9cf2e7", "min": 20, "cost": 336, "name": "Caja Pizza", "unit": "u", "stock": 95}	\N
60	2026-12-03 13:39:46.005398-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	4f422f2d-bacd-49d7-8ea7-5342aed67783	crear	\N	{"id": "4f422f2d-bacd-49d7-8ea7-5342aed67783", "min": 20, "cost": 200, "name": "Caja Empanadas", "unit": "u", "stock": 100}	\N
61	2026-12-03 13:40:20.713158-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	fcee71c5-342d-4e15-a40d-56fb426b73fb	crear	\N	{"id": "fcee71c5-342d-4e15-a40d-56fb426b73fb", "min": 20, "cost": 200, "name": "Caja Hamburguesa/Lomito", "unit": "kg", "stock": 90}	\N
62	2026-12-03 13:49:01.77476-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b218fefb-9de7-4091-b930-66b91eb3cfaa	editar	{"id": "b218fefb-9de7-4091-b930-66b91eb3cfaa", "min": 0.5, "cost": 545, "name": "Sal Fina", "unit": "kg", "stock": 4}	{"id": "b218fefb-9de7-4091-b930-66b91eb3cfaa", "min": 0.5, "cost": 1090, "name": "Sal Fina", "unit": "kg", "stock": 4}	\N
63	2026-12-03 13:51:43.226509-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	189f4e09-11b2-4b66-a1e7-8e21922f04e9	crear	\N	{"id": "189f4e09-11b2-4b66-a1e7-8e21922f04e9", "min": 10, "cost": 202, "name": "Prepizza", "unit": "u", "stock": 14}	\N
64	2026-12-03 13:53:11.405003-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	287ac188-ab62-4133-8cb8-1fe5c2ba81c6	crear	\N	{"id": "287ac188-ab62-4133-8cb8-1fe5c2ba81c6", "min": 2, "cost": 1500, "name": "Cebolla", "unit": "kg", "stock": 0}	\N
65	2026-12-03 13:57:11.121145-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	bbc3b0ae-d391-4f6f-b0b3-92f5cb5fb974	editar	{"id": "bbc3b0ae-d391-4f6f-b0b3-92f5cb5fb974", "min": 2, "cost": 2950, "name": "Tomate Triturado", "unit": "kg", "stock": 8}	{"id": "bbc3b0ae-d391-4f6f-b0b3-92f5cb5fb974", "min": 2, "cost": 1475, "name": "Tomate Triturado", "unit": "kg", "stock": 8}	\N
66	2026-12-03 13:57:44.353466-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	ccfd91fb-ca81-440d-bf5b-00c92149cdb6	crear	\N	{"id": "ccfd91fb-ca81-440d-bf5b-00c92149cdb6", "min": 2, "cost": 1725, "name": "Salsa para Pizza", "unit": "kg", "stock": 8}	\N
67	2026-12-03 14:00:21.425132-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0dd915ee-731a-4501-864c-84e94e349a3f	crear	\N	{"name": "Muzza", "price": 7000, "stock": null, "active": true, "recipe": [["35a64e9b-02f9-4038-8f07-13f20cff2451", 8], ["ccfd91fb-ca81-440d-bf5b-00c92149cdb6", 100], ["4b2282dd-7af3-435f-90c9-26581b9cf2e7", 1], ["189f4e09-11b2-4b66-a1e7-8e21922f04e9", 1], ["b4e212cb-1bb5-4d77-8bed-f0aa40369313", 250]], "prepMin": 10, "categoryId": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	\N
68	2026-12-03 14:14:32.990866-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	c7a2d38d-6501-41e6-a1ed-23da96964462	crear	\N	{"name": "Calabresa", "price": 12000, "stock": null, "active": true, "recipe": [["35a64e9b-02f9-4038-8f07-13f20cff2451", 8], ["189f4e09-11b2-4b66-a1e7-8e21922f04e9", 1], ["ccfd91fb-ca81-440d-bf5b-00c92149cdb6", 100], ["b4e212cb-1bb5-4d77-8bed-f0aa40369313", 250], ["5a6c9051-cd58-4212-977e-72e9a45df542", 150]], "prepMin": 10, "categoryId": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	\N
69	2026-12-03 14:16:55.667983-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	caabb037-f997-42b0-806d-1a1164fb1c32	crear	\N	{"name": "Fugazeta", "price": 10000, "stock": null, "active": true, "recipe": [["35a64e9b-02f9-4038-8f07-13f20cff2451", 8], ["189f4e09-11b2-4b66-a1e7-8e21922f04e9", 1], ["287ac188-ab62-4133-8cb8-1fe5c2ba81c6", 150], ["ccfd91fb-ca81-440d-bf5b-00c92149cdb6", 100], ["b4e212cb-1bb5-4d77-8bed-f0aa40369313", 250], ["4b2282dd-7af3-435f-90c9-26581b9cf2e7", 1]], "prepMin": 10, "categoryId": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	\N
70	2026-12-03 14:17:49.719911-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	c7a2d38d-6501-41e6-a1ed-23da96964462	editar	{"id": "c7a2d38d-6501-41e6-a1ed-23da96964462", "name": "Calabresa", "price": 12000, "stock": null, "active": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Calabresa", "price": 12000, "stock": null, "active": true, "prepMin": 10}	\N
71	2026-12-03 14:18:32.938079-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	c64db342-b7e6-456d-a071-0da2d8d19687	crear	\N	{"id": "c64db342-b7e6-456d-a071-0da2d8d19687", "min": 0.05, "cost": 2000, "name": "Morron Rojo", "unit": "kg", "stock": 0}	\N
72	2026-12-03 14:19:23.853622-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	crear	\N	{"id": "24a2471c-dbfa-4592-bcd4-5a8c02fa40b8", "min": 30, "cost": 200, "name": "Huevos", "unit": "u", "stock": 0}	\N
73	2026-12-03 14:21:15.480826-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	ae548a63-9f92-49f3-835d-416ff63e3454	crear	\N	{"id": "ae548a63-9f92-49f3-835d-416ff63e3454", "min": 0.5, "cost": 13150, "name": "Jamon Cocido", "unit": "kg", "stock": 1}	\N
74	2026-12-03 14:23:09.35498-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	c415e7c5-f88c-4134-a009-1572b475597a	crear	\N	{"name": "Especial", "price": 14000, "stock": null, "active": true, "recipe": [["35a64e9b-02f9-4038-8f07-13f20cff2451", 8], ["4b2282dd-7af3-435f-90c9-26581b9cf2e7", 1], ["ccfd91fb-ca81-440d-bf5b-00c92149cdb6", 100], ["ae548a63-9f92-49f3-835d-416ff63e3454", 150], ["189f4e09-11b2-4b66-a1e7-8e21922f04e9", 1], ["b4e212cb-1bb5-4d77-8bed-f0aa40369313", 250], ["c64db342-b7e6-456d-a071-0da2d8d19687", 50], ["24a2471c-dbfa-4592-bcd4-5a8c02fa40b8", 2]], "prepMin": 10, "categoryId": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	\N
75	2026-12-03 14:23:48.135423-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	3c142107-8b41-4e33-9b30-380e2073b9b5	crear	\N	{"id": "3c142107-8b41-4e33-9b30-380e2073b9b5", "min": 1, "cost": 3000, "name": "Tomate", "unit": "kg", "stock": 0}	\N
76	2026-12-03 14:25:52.049698-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	b351b284-9874-47a9-8805-451b10dc74bb	crear	\N	{"name": "Napolitana", "price": 10000, "stock": null, "active": true, "recipe": [["35a64e9b-02f9-4038-8f07-13f20cff2451", 8], ["4b2282dd-7af3-435f-90c9-26581b9cf2e7", 1], ["189f4e09-11b2-4b66-a1e7-8e21922f04e9", 1], ["ccfd91fb-ca81-440d-bf5b-00c92149cdb6", 100], ["3c142107-8b41-4e33-9b30-380e2073b9b5", 100], ["b4e212cb-1bb5-4d77-8bed-f0aa40369313", 250]], "prepMin": 10, "categoryId": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	\N
77	2026-12-03 14:26:24.972167-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b50fe91a-2532-4f2d-b32c-7dd6f44e1369	crear	\N	{"id": "b50fe91a-2532-4f2d-b32c-7dd6f44e1369", "min": 2, "cost": 7500, "name": "Carne", "unit": "kg", "stock": 2}	\N
78	2026-12-03 14:26:59.610789-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b5a686e1-c9d6-4dc2-990e-9004184dce6e	crear	\N	{"id": "b5a686e1-c9d6-4dc2-990e-9004184dce6e", "min": 20, "cost": 750, "name": "Blend", "unit": "u", "stock": 50}	\N
79	2026-12-03 14:30:03.039806-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	0309a102-05ed-42ac-9f96-54133747bd12	crear	\N	{"id": "0309a102-05ed-42ac-9f96-54133747bd12", "min": 20, "cost": 200, "name": "Pan Hamburguesa", "unit": "u", "stock": 40}	\N
80	2026-12-03 14:31:16.23227-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	2bb4fde0-dfc8-4fa3-92b9-d232412642a7	crear	\N	{"id": "2bb4fde0-dfc8-4fa3-92b9-d232412642a7", "min": 5, "cost": 300, "name": "Pan Lomo", "unit": "u", "stock": 12}	\N
81	2026-12-03 14:32:58.721117-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	d1f888c1-c1f5-4aa6-9ef7-631f94bb93a1	crear	\N	{"id": "d1f888c1-c1f5-4aa6-9ef7-631f94bb93a1", "min": 4, "cost": 4250, "name": "Carne Lomo", "unit": "u", "stock": 7}	\N
82	2026-12-03 20:15:13.430368-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b4e212cb-1bb5-4d77-8bed-f0aa40369313	editar	{"id": "b4e212cb-1bb5-4d77-8bed-f0aa40369313", "min": 1, "cost": 13685, "name": "Mozzarella", "unit": "kg", "stock": 3.5}	{"id": "b4e212cb-1bb5-4d77-8bed-f0aa40369313", "min": 1, "cost": 13685, "name": "Mozzarella", "unit": "kg", "stock": 6}	\N
83	2026-12-03 20:15:33.216439-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	ae548a63-9f92-49f3-835d-416ff63e3454	editar	{"id": "ae548a63-9f92-49f3-835d-416ff63e3454", "min": 0.5, "cost": 13150, "name": "Jamon Cocido", "unit": "kg", "stock": 1}	{"id": "ae548a63-9f92-49f3-835d-416ff63e3454", "min": 0.5, "cost": 13150, "name": "Jamon Cocido", "unit": "kg", "stock": 2}	\N
84	2026-12-03 20:21:42.29865-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5	crear	\N	{"id": "d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5", "min": 0.5, "cost": 11475, "name": "Queso Barra noal", "unit": "kg", "stock": 1}	\N
85	2026-12-03 20:22:59.962718-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	fcee71c5-342d-4e15-a40d-56fb426b73fb	borrar	\N	\N	\N
86	2026-12-03 20:23:24.685141-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	51bcfd37-35db-4111-b763-c990af473ed5	crear	\N	{"id": "51bcfd37-35db-4111-b763-c990af473ed5", "min": 20, "cost": 200, "name": "Caja Hamburguesa/lomito", "unit": "u", "stock": 100}	\N
87	2026-12-03 20:26:31.800069-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	43917f96-b967-4c4f-9678-1958394f3757	crear	\N	{"name": "Hamburguesa Comun", "price": 5000, "stock": null, "active": true, "recipe": [["51bcfd37-35db-4111-b763-c990af473ed5", 1], ["b5a686e1-c9d6-4dc2-990e-9004184dce6e", 1], ["0309a102-05ed-42ac-9f96-54133747bd12", 1], ["d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5", 40], ["3c142107-8b41-4e33-9b30-380e2073b9b5", 50]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001"}	\N
88	2026-12-03 20:27:58.0407-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba	crear	\N	{"id": "ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba", "min": 0.1, "cost": 1500, "name": "Lechuga", "unit": "kg", "stock": 0.4}	\N
89	2026-12-03 20:28:29.908858-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	43917f96-b967-4c4f-9678-1958394f3757	editar	{"id": "43917f96-b967-4c4f-9678-1958394f3757", "name": "Hamburguesa Comun", "price": 5000, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Hamburguesa Comun", "price": 5000, "stock": null, "active": true, "prepMin": 10}	\N
90	2026-12-03 20:31:54.369642-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ffe57230-f715-48a8-8ba9-e60892ca79e8	crear	\N	{"name": "Hamburguesa comun cheddar", "price": 5000, "stock": null, "active": true, "recipe": [["b5a686e1-c9d6-4dc2-990e-9004184dce6e", 1], ["0309a102-05ed-42ac-9f96-54133747bd12", 1], ["eb7c4cf1-14aa-4919-abe9-0fcccfd58087", 40], ["287ac188-ab62-4133-8cb8-1fe5c2ba81c6", 40], ["51bcfd37-35db-4111-b763-c990af473ed5", 1]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001"}	\N
91	2026-12-03 20:32:06.081156-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	43917f96-b967-4c4f-9678-1958394f3757	editar	{"id": "43917f96-b967-4c4f-9678-1958394f3757", "name": "Hamburguesa Comun", "price": 5000, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Hamburguesa Comun", "price": 4500, "prepMin": 10}	\N
110	2026-12-03 20:54:52.244673-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d	crear	\N	{"name": "Sprite", "price": 4000, "stock": null, "active": true, "recipe": [["13eab501-683c-4421-94b9-e620199e41e1", 1]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000003"}	\N
111	2026-12-03 20:55:20.938791-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	abrir	\N	{"businessDay": "2026-12-03", "openingCash": 0}	\N
301	2026-12-08 19:11:10.057105-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	9914558b-e169-403c-a286-d5126e8f02bd	abrir	\N	{"businessDay": "2026-12-08", "openingCash": 0}	\N
92	2026-12-03 20:35:11.843026-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	df33e36a-51ce-4188-84a1-b78c448958b8	crear	\N	{"name": "Hamburguesa Completa", "price": 7500, "stock": null, "active": true, "recipe": [["51bcfd37-35db-4111-b763-c990af473ed5", 1], ["b5a686e1-c9d6-4dc2-990e-9004184dce6e", 1], ["0309a102-05ed-42ac-9f96-54133747bd12", 1], ["24a2471c-dbfa-4592-bcd4-5a8c02fa40b8", 1], ["ae548a63-9f92-49f3-835d-416ff63e3454", 50], ["d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5", 50], ["3c142107-8b41-4e33-9b30-380e2073b9b5", 40], ["ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba", 40]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001"}	\N
93	2026-12-03 20:38:55.072239-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	crear	\N	{"name": "Doble Bacon Cheddar", "price": 8000, "stock": null, "active": true, "recipe": [["b5a686e1-c9d6-4dc2-990e-9004184dce6e", 2], ["51bcfd37-35db-4111-b763-c990af473ed5", 1], ["24a2471c-dbfa-4592-bcd4-5a8c02fa40b8", 1], ["287ac188-ab62-4133-8cb8-1fe5c2ba81c6", 20], ["eb7c4cf1-14aa-4919-abe9-0fcccfd58087", 80], ["0309a102-05ed-42ac-9f96-54133747bd12", 1], ["8a2f7b63-e1a7-40c3-8a97-ba003a78f7c5", 30]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001"}	\N
94	2026-12-03 20:39:26.649534-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	editar	{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "name": "Doble Bacon Cheddar", "price": 8000, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Doble Bacon Cheddar", "price": 9000, "prepMin": 10}	\N
95	2026-12-03 20:39:47.661839-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	43917f96-b967-4c4f-9678-1958394f3757	editar	{"id": "43917f96-b967-4c4f-9678-1958394f3757", "name": "Hamburguesa Comun", "price": 4500, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Comun", "price": 4500, "stock": null, "active": true, "prepMin": 10}	\N
96	2026-12-03 20:40:01.495965-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ffe57230-f715-48a8-8ba9-e60892ca79e8	editar	{"id": "ffe57230-f715-48a8-8ba9-e60892ca79e8", "name": "Hamburguesa comun cheddar", "price": 5000, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "comun cheddar", "price": 5000, "stock": null, "active": true, "prepMin": 10}	\N
97	2026-12-03 20:40:09.251738-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	df33e36a-51ce-4188-84a1-b78c448958b8	editar	{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "name": "Hamburguesa Completa", "price": 7500, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Completa", "price": 7500, "stock": null, "active": true, "prepMin": 10}	\N
98	2026-12-03 20:42:36.021013-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	crear	\N	{"name": "Completo", "price": 15000, "stock": null, "active": true, "recipe": [["51bcfd37-35db-4111-b763-c990af473ed5", 1], ["d1f888c1-c1f5-4aa6-9ef7-631f94bb93a1", 1], ["2bb4fde0-dfc8-4fa3-92b9-d232412642a7", 1], ["ae548a63-9f92-49f3-835d-416ff63e3454", 50], ["24a2471c-dbfa-4592-bcd4-5a8c02fa40b8", 1], ["d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5", 80], ["ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba", 30], ["3c142107-8b41-4e33-9b30-380e2073b9b5", 50]], "prepMin": 10, "categoryId": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	\N
99	2026-12-03 20:44:10.019821-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	71c2dae3-faaa-4956-b545-9a656ce19abd	crear	\N	{"id": "71c2dae3-faaa-4956-b545-9a656ce19abd", "min": 4, "cost": 1500, "name": "Papa", "unit": "kg", "stock": 1}	\N
100	2026-12-03 20:46:11.776954-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	994bdcc1-f71b-4d56-b789-8e2afc3791a7	crear	\N	{"name": "Papas porcion chica", "price": 3000, "stock": null, "active": true, "recipe": [["71c2dae3-faaa-4956-b545-9a656ce19abd", 120]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000002"}	\N
101	2026-12-03 20:46:46.159897-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	crear	\N	{"name": "Papa Porcion Grande", "price": 3000, "stock": null, "active": true, "recipe": [["71c2dae3-faaa-4956-b545-9a656ce19abd", 150]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001"}	\N
102	2026-12-03 20:46:53.182058-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	editar	{"id": "58f44e3d-51f9-4ae7-8b7a-ac5b7308929b", "name": "Papa Porcion Grande", "price": 3000, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000002", "name": "Papa Porcion Grande", "price": 3000, "stock": null, "active": true, "prepMin": 10}	\N
103	2026-12-03 20:47:05.450298-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	994bdcc1-f71b-4d56-b789-8e2afc3791a7	editar	{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "name": "Papas porcion chica", "price": 3000, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000002"}	{"cat": "11111111-1111-4111-8111-000000000002", "name": "Papas porcion chica", "price": 2500, "prepMin": 10}	\N
104	2026-12-03 20:48:27.664597-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	6f27c336-f43b-4639-a440-5dbfa9434ea9	crear	\N	{"name": "Golden", "price": 4500, "stock": null, "active": true, "recipe": [["d442a5bb-0225-4703-841f-55a158ddd7d1", 1000]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000003"}	\N
105	2026-12-03 20:50:05.651581-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	bcd88db0-50dc-4212-b198-8a3485f2463b	crear	\N	{"id": "bcd88db0-50dc-4212-b198-8a3485f2463b", "min": 10, "cost": 2625, "name": "Bajo Cero", "unit": "l", "stock": 36}	\N
106	2026-12-03 20:52:12.900471-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	0bc17d8a-ba4e-4228-88f1-49dcdcb85d9a	crear	\N	{"id": "0bc17d8a-ba4e-4228-88f1-49dcdcb85d9a", "min": 10, "cost": 3000, "name": "Coca Cola", "unit": "l", "stock": 2}	\N
107	2026-12-03 20:52:37.088622-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	13eab501-683c-4421-94b9-e620199e41e1	crear	\N	{"id": "13eab501-683c-4421-94b9-e620199e41e1", "min": 5, "cost": 3000, "name": "Sprite", "unit": "u", "stock": 9}	\N
108	2026-12-03 20:53:50.197413-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	61ae9ff9-37a3-47cb-a87a-2bd8a8306f59	crear	\N	{"name": "Bajo Cero", "price": 4000, "stock": null, "active": true, "recipe": [["bcd88db0-50dc-4212-b198-8a3485f2463b", 1000]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000003"}	\N
109	2026-12-03 20:54:26.55162-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	802ebc33-1123-4df5-81cd-42bfb009b28a	crear	\N	{"name": "Coca Cola", "price": 4000, "stock": null, "active": true, "recipe": [["0bc17d8a-ba4e-4228-88f1-49dcdcb85d9a", 1000]], "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000003"}	\N
112	2026-12-03 20:55:54.986677-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	994bdcc1-f71b-4d56-b789-8e2afc3791a7	editar	{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "name": "Papas porcion chica", "price": 2500, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000002"}	{"cat": "11111111-1111-4111-8111-000000000002", "name": "Papas porcion chica", "price": 2500, "stock": null, "active": true, "prepMin": 10}	\N
113	2026-12-03 20:56:17.51152-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	editar	{"id": "58f44e3d-51f9-4ae7-8b7a-ac5b7308929b", "name": "Papa Porcion Grande", "price": 3000, "stock": null, "active": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000002"}	{"cat": "11111111-1111-4111-8111-000000000002", "name": "Papa Porcion Grande", "price": 3000, "stock": null, "active": true, "prepMin": 10}	\N
114	2026-12-03 21:04:32.332346-03	3e48deac-9672-4089-8718-47eedb8b61fb	category	0a1e2f95-be9a-4f18-8cd1-adbd1e04e3fc	crear	\N	{"id": "0a1e2f95-be9a-4f18-8cd1-adbd1e04e3fc", "icon": "grid", "sort": 5, "label": "Promos"}	\N
115	2026-12-03 21:04:52.280907-03	3e48deac-9672-4089-8718-47eedb8b61fb	category	0a1e2f95-be9a-4f18-8cd1-adbd1e04e3fc	borrar	\N	\N	\N
116	2026-12-03 21:34:00.646265-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c58e3360-54f4-4611-9f7e-2fa6de72a527	crear	\N	{"total": 4500, "number": 1, "payStatus": "pagado"}	\N
117	2026-12-04 12:57:59.607144-03	3e48deac-9672-4089-8718-47eedb8b61fb	category	e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b	crear	\N	{"id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "icon": "sparkle", "sort": 6, "label": "Empanadas"}	\N
118	2026-12-04 13:04:27.782668-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	a2678b12-1ce0-44dc-bd77-699559b0a6b5	crear	\N	{"id": "a2678b12-1ce0-44dc-bd77-699559b0a6b5", "min": 24, "cost": 166, "name": "Tapa Empanada", "unit": "u", "stock": 36}	\N
119	2026-12-04 13:13:12.136289-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	crear	\N	{"name": "Carne", "price": 12000, "stock": null, "active": true, "recipe": [["a2678b12-1ce0-44dc-bd77-699559b0a6b5", 1], ["24a2471c-dbfa-4592-bcd4-5a8c02fa40b8", 0.2], ["b50fe91a-2532-4f2d-b32c-7dd6f44e1369", 21], ["287ac188-ab62-4133-8cb8-1fe5c2ba81c6", 20], ["c64db342-b7e6-456d-a071-0da2d8d19687", 10]], "prepMin": 10, "categoryId": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	\N
120	2026-12-04 13:13:59.153759-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b6e1a29f-a042-4426-bfe0-1535bdbc32c3	crear	\N	{"id": "b6e1a29f-a042-4426-bfe0-1535bdbc32c3", "min": 0.2, "cost": 1500, "name": "Morron Verde", "unit": "kg", "stock": 0}	\N
121	2026-12-04 13:14:18.591999-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "name": "Carne", "price": 12000, "stock": null, "active": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Carne", "price": 12000, "stock": null, "active": true, "prepMin": 10}	\N
122	2026-12-04 13:14:25.461836-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "name": "Carne", "price": 12000, "stock": null, "active": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Carne", "price": 1000, "prepMin": 10}	\N
123	2026-12-04 13:16:47.239996-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	crear	\N	{"name": "Jamon y Queso", "price": 1200, "stock": null, "active": true, "recipe": [["ae548a63-9f92-49f3-835d-416ff63e3454", 9], ["b4e212cb-1bb5-4d77-8bed-f0aa40369313", 20], ["a2678b12-1ce0-44dc-bd77-699559b0a6b5", 1]], "prepMin": 10, "categoryId": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	\N
124	2026-12-04 13:18:39.070141-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	editar	{"id": "a55c1d5a-b00e-42fd-8789-2c7f1846db5e", "name": "Jamon y Queso", "price": 1200, "stock": null, "active": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Jamon y Queso", "price": 116666, "prepMin": 10}	\N
125	2026-12-04 13:18:58.663266-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	editar	{"id": "a55c1d5a-b00e-42fd-8789-2c7f1846db5e", "name": "Jamon y Queso", "price": 116666, "stock": null, "active": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Jamon y Queso", "price": 11166, "prepMin": 10}	\N
126	2026-12-04 13:19:11.02356-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	editar	{"id": "a55c1d5a-b00e-42fd-8789-2c7f1846db5e", "name": "Jamon y Queso", "price": 11166, "stock": null, "active": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Jamon y Queso", "price": 1166, "prepMin": 10}	\N
127	2026-12-04 13:33:50.44847-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0dd915ee-731a-4501-864c-84e94e349a3f	editar	{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "name": "Muzza", "price": 7000, "stock": null, "active": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Muzza", "price": 9000, "prepMin": 10}	\N
128	2026-12-04 13:34:25.604756-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0dd915ee-731a-4501-864c-84e94e349a3f	editar	{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "name": "Muzza", "price": 9000, "stock": null, "active": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Muzza", "price": 9500, "prepMin": 10}	\N
129	2026-12-04 18:26:59.483056-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	802ebc33-1123-4df5-81cd-42bfb009b28a	editar	{"id": "802ebc33-1123-4df5-81cd-42bfb009b28a", "name": "Coca Cola", "price": 4000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Coca Cola", "price": 4000, "stock": null, "active": true, "kitchen": false, "prepMin": 10}	\N
130	2026-12-04 18:27:05.834452-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	61ae9ff9-37a3-47cb-a87a-2bd8a8306f59	editar	{"id": "61ae9ff9-37a3-47cb-a87a-2bd8a8306f59", "name": "Bajo Cero", "price": 4000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Bajo Cero", "price": 4000, "stock": null, "active": true, "kitchen": false, "prepMin": 10}	\N
131	2026-12-04 18:28:22.865615-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d	editar	{"id": "eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d", "name": "Sprite", "price": 4000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Sprite", "price": 4000, "stock": null, "active": true, "kitchen": false, "prepMin": 10}	\N
132	2026-12-04 18:28:31.111674-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	6f27c336-f43b-4639-a440-5dbfa9434ea9	editar	{"id": "6f27c336-f43b-4639-a440-5dbfa9434ea9", "name": "Golden", "price": 4500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Golden", "price": 4500, "stock": null, "active": true, "kitchen": false, "prepMin": 10}	\N
133	2026-12-04 18:29:45.395487-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	287ac188-ab62-4133-8cb8-1fe5c2ba81c6	editar	{"id": "287ac188-ab62-4133-8cb8-1fe5c2ba81c6", "min": 2, "cost": 1500, "name": "Cebolla", "unit": "kg", "stock": 0}	{"id": "287ac188-ab62-4133-8cb8-1fe5c2ba81c6", "min": 2, "cost": 1500, "name": "Cebolla", "unit": "kg", "stock": 20}	\N
134	2026-12-04 19:31:38.61282-03	3e48deac-9672-4089-8718-47eedb8b61fb	category	218e27c6-21f8-487d-89f5-4428eef531cd	crear	\N	{"id": "218e27c6-21f8-487d-89f5-4428eef531cd", "icon": "package", "sort": 7, "label": "Promos"}	\N
135	2026-12-04 19:32:22.908153-03	3e48deac-9672-4089-8718-47eedb8b61fb	category	218e27c6-21f8-487d-89f5-4428eef531cd	editar	{"id": "218e27c6-21f8-487d-89f5-4428eef531cd", "icon": "package", "label": "Promos"}	{"id": "218e27c6-21f8-487d-89f5-4428eef531cd", "icon": "package", "sort": 7, "label": "Promos"}	\N
136	2026-12-04 19:34:43.430048-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	94601575-bf18-4013-8b1b-3d284baf1dbb	crear	\N	{"name": "Promo 2 burgers + papas", "price": 6000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "218e27c6-21f8-487d-89f5-4428eef531cd", "components": [["994bdcc1-f71b-4d56-b789-8e2afc3791a7", 1], ["df33e36a-51ce-4188-84a1-b78c448958b8", 2]]}	\N
137	2026-12-04 19:43:18.977792-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "name": "Carne", "price": 1000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Unidad Empanada Carne", "price": 1000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
138	2026-12-04 19:43:45.240323-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	editar	{"id": "a55c1d5a-b00e-42fd-8789-2c7f1846db5e", "name": "Jamon y Queso", "price": 1166, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Jamon y Queso", "price": 1166, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
139	2026-12-04 19:43:55.511183-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "name": "Unidad Empanada Carne", "price": 1000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada de Carne", "price": 1000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
140	2026-12-04 19:44:03.833017-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "name": "Empanada de Carne", "price": 1000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Carne", "price": 1000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
141	2026-12-04 19:44:15.544213-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	editar	{"id": "8bf1b8bb-59e7-4c96-a18d-fb2307594c9e", "name": "Completo", "price": 15000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "name": "Lomo Completo", "price": 15000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
142	2026-12-04 19:44:43.367172-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	editar	{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "name": "Doble Bacon Cheddar", "price": 9000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger Doble Bacon Cheddar", "price": 9000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
143	2026-12-04 19:45:10.28086-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	df33e36a-51ce-4188-84a1-b78c448958b8	editar	{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "name": "Completa", "price": 7500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger  Completa", "price": 7500, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
144	2026-12-04 19:45:22.093076-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ffe57230-f715-48a8-8ba9-e60892ca79e8	editar	{"id": "ffe57230-f715-48a8-8ba9-e60892ca79e8", "name": "comun cheddar", "price": 5000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger cheddar comun", "price": 5000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
145	2026-12-04 19:45:25.80279-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	editar	{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "name": "Burger Doble Bacon Cheddar", "price": 9000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger Doble Bacon Cheddar", "price": 9000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
146	2026-12-04 19:45:35.724047-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	43917f96-b967-4c4f-9678-1958394f3757	editar	{"id": "43917f96-b967-4c4f-9678-1958394f3757", "name": "Comun", "price": 4500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger Comun", "price": 4500, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
147	2026-12-04 19:45:54.174984-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	b351b284-9874-47a9-8805-451b10dc74bb	editar	{"id": "b351b284-9874-47a9-8805-451b10dc74bb", "name": "Napolitana", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Napolitana", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
179	2026-12-04 22:20:31.93137-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d7888068-dea1-4a31-afc7-850cd4d1aacb	cobrar	\N	{"amount": 13000, "method": "transferencia"}	\N
148	2026-12-04 19:46:09.498388-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	c415e7c5-f88c-4134-a009-1572b475597a	editar	{"id": "c415e7c5-f88c-4134-a009-1572b475597a", "name": "Especial", "price": 14000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Especial", "price": 14000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
149	2026-12-04 19:46:14.6279-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	caabb037-f997-42b0-806d-1a1164fb1c32	editar	{"id": "caabb037-f997-42b0-806d-1a1164fb1c32", "name": "Fugazeta", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Fugazeta", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
150	2026-12-04 19:46:18.418491-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0dd915ee-731a-4501-864c-84e94e349a3f	editar	{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "name": "Muzza", "price": 9500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Muzza", "price": 9500, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
151	2026-12-04 19:46:21.266593-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	c7a2d38d-6501-41e6-a1ed-23da96964462	editar	{"id": "c7a2d38d-6501-41e6-a1ed-23da96964462", "name": "Calabresa", "price": 12000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Calabresa", "price": 12000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
152	2026-12-04 19:46:30.720523-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	6f27c336-f43b-4639-a440-5dbfa9434ea9	editar	{"id": "6f27c336-f43b-4639-a440-5dbfa9434ea9", "name": "Golden", "price": 4500, "stock": null, "active": true, "kitchen": false, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Cerveza Golden", "price": 4500, "stock": null, "active": true, "kitchen": false, "prepMin": 10, "components": []}	\N
153	2026-12-04 19:46:38.759367-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	61ae9ff9-37a3-47cb-a87a-2bd8a8306f59	editar	{"id": "61ae9ff9-37a3-47cb-a87a-2bd8a8306f59", "name": "Bajo Cero", "price": 4000, "stock": null, "active": true, "kitchen": false, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Cerveza Bajo Cero", "price": 4000, "stock": null, "active": true, "kitchen": false, "prepMin": 10, "components": []}	\N
154	2026-12-04 19:46:44.795759-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	802ebc33-1123-4df5-81cd-42bfb009b28a	editar	{"id": "802ebc33-1123-4df5-81cd-42bfb009b28a", "name": "Coca Cola", "price": 4000, "stock": null, "active": true, "kitchen": false, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Gaseosa Coca Cola", "price": 4000, "stock": null, "active": true, "kitchen": false, "prepMin": 10, "components": []}	\N
155	2026-12-04 19:46:49.917849-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d	editar	{"id": "eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d", "name": "Sprite", "price": 4000, "stock": null, "active": true, "kitchen": false, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Gaseosa Sprite", "price": 4000, "stock": null, "active": true, "kitchen": false, "prepMin": 10, "components": []}	\N
156	2026-12-04 20:01:33.24203-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	270e82f5-f207-4522-a4d2-8393e4be1e1a	crear	\N	{"total": 31000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
157	2026-12-04 20:05:30.588077-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a00744fa-6e51-4114-b2a5-0d426ac00d97	crear	\N	{"name": "Medallon extra", "price": 1000, "stock": null, "active": true, "recipe": [["b5a686e1-c9d6-4dc2-990e-9004184dce6e", 1]], "kitchen": true, "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001", "components": []}	\N
158	2026-12-04 20:09:51.80585-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c58e3360-54f4-4611-9f7e-2fa6de72a527	cancelar	{"total": 4500, "number": 1, "status": "listo", "payStatus": "pagado"}	{"status": "cancelado", "refunded": 4500, "stockReturned": false}	Cargado por error
159	2026-12-04 20:25:12.660419-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	crear	\N	{"name": "Promo Doble Bacon Chedar", "price": 5000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001", "components": [["ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", 1]]}	\N
160	2026-12-04 20:25:34.813331-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	editar	{"id": "fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62", "name": "Promo Doble Bacon Chedar", "price": 5000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "218e27c6-21f8-487d-89f5-4428eef531cd", "name": "Promo Doble Bacon Chedar", "price": 5000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": [["ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", 1]]}	\N
161	2026-12-04 20:26:46.275849-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	f01c87da-4a28-4367-91eb-af5b47551826	crear	\N	{"name": "Promo Muzza", "price": 7000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "218e27c6-21f8-487d-89f5-4428eef531cd", "components": [["0dd915ee-731a-4501-864c-84e94e349a3f", 1]]}	\N
162	2026-12-04 20:26:58.223819-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	270e82f5-f207-4522-a4d2-8393e4be1e1a	cancelar	{"total": 31000, "number": 2, "status": "preparando", "payStatus": "pendiente"}	{"status": "cancelado", "refunded": 0, "stockReturned": false}	Cargado por error
163	2026-12-04 20:27:26.803326-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6163d05e-e570-4fd0-907c-9295930a7556	crear	\N	{"total": 26000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
164	2026-12-04 20:28:29.260661-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6163d05e-e570-4fd0-907c-9295930a7556	cobrar	\N	{"amount": 26000, "method": "efectivo"}	\N
165	2026-12-04 20:47:47.617449-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c7ce1da2-07f1-42a7-87c2-fce20c81bcee	crear	\N	{"total": 5000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
166	2026-12-04 20:47:50.591301-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	23de0585-8964-49ed-9b55-97e3a68e6fe3	crear	\N	{"total": 5000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
167	2026-12-04 20:58:46.489141-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1549433e-8fe8-40c0-a6ff-a8968a274c89	crear	\N	{"total": 21000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
168	2026-12-04 21:06:18.655625-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	23de0585-8964-49ed-9b55-97e3a68e6fe3	cobrar	\N	{"amount": 5000, "method": "transferencia"}	\N
169	2026-12-04 21:31:31.888334-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	61dde5b6-5117-43fb-8156-ab025e7210a0	crear	\N	{"total": 12000, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
170	2026-12-04 21:41:45.774462-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	275b52e4-6afe-4682-9dbe-56c987082593	crear	\N	{"total": 6000, "number": 8, "payStatus": "pendiente", "skipKitchen": false}	\N
171	2026-12-04 21:55:23.960689-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d7888068-dea1-4a31-afc7-850cd4d1aacb	crear	\N	{"total": 13000, "number": 9, "payStatus": "pendiente", "skipKitchen": false}	\N
172	2026-12-04 21:57:29.668058-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1549433e-8fe8-40c0-a6ff-a8968a274c89	cobrar	\N	{"amount": 21000, "method": "efectivo"}	\N
173	2026-12-04 21:58:07.454716-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c7ce1da2-07f1-42a7-87c2-fce20c81bcee	cobrar	\N	{"amount": 5000, "method": "transferencia"}	\N
174	2026-12-04 22:02:24.346492-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d41f198c-fce2-4ac6-adee-c791989fd7bb	crear	\N	{"total": 20000, "number": 10, "payStatus": "pendiente", "skipKitchen": false}	\N
175	2026-12-04 22:03:24.120675-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6b745301-5d14-438a-8c35-e4ce52ebff05	crear	\N	{"total": 6000, "number": 11, "payStatus": "pagado", "skipKitchen": false}	\N
176	2026-12-04 22:08:28.818056-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	275b52e4-6afe-4682-9dbe-56c987082593	cobrar	\N	{"amount": 6000, "method": "transferencia"}	\N
177	2026-12-04 22:12:11.026551-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f46f4ba8-2686-4821-8d28-103f68f3054e	crear	\N	{"total": 24000, "number": 12, "payStatus": "pendiente", "skipKitchen": false}	\N
178	2026-12-04 22:15:12.996168-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	61dde5b6-5117-43fb-8156-ab025e7210a0	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
180	2026-12-04 22:23:47.548395-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	db5d260b-fa5a-42b3-b6c8-51403ae429cd	crear	\N	{"total": 12000, "number": 13, "payStatus": "pendiente", "skipKitchen": false}	\N
181	2026-12-04 22:24:26.338415-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	db5d260b-fa5a-42b3-b6c8-51403ae429cd	cancelar	{"total": 12000, "number": 13, "status": "nuevo", "payStatus": "pendiente"}	{"status": "cancelado", "refunded": 0, "stockReturned": true}	Cargado por error
182	2026-12-04 22:24:35.042604-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	548e6d9a-eb2a-4454-810e-db0b824a7f26	crear	\N	{"total": 6000, "number": 14, "payStatus": "pendiente", "skipKitchen": false}	\N
183	2026-12-04 22:25:37.438308-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f46f887a-bfd8-42e0-9996-142476588aac	crear	\N	{"total": 12000, "number": 15, "payStatus": "pendiente", "skipKitchen": false}	\N
184	2026-12-04 22:30:14.110708-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f46f4ba8-2686-4821-8d28-103f68f3054e	cobrar	\N	{"amount": 24000, "method": "efectivo"}	\N
185	2026-12-04 22:33:18.270066-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f46f887a-bfd8-42e0-9996-142476588aac	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
186	2026-12-04 22:38:57.066278-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	crear	\N	{"total": 18000, "number": 16, "payStatus": "pendiente", "skipKitchen": false}	\N
187	2026-12-04 22:41:18.023307-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d41f198c-fce2-4ac6-adee-c791989fd7bb	cobrar	\N	{"amount": 20000, "method": "efectivo"}	\N
188	2026-12-04 22:45:50.668312-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	548e6d9a-eb2a-4454-810e-db0b824a7f26	cobrar	\N	{"amount": 6000, "method": "efectivo"}	\N
189	2026-12-04 23:05:01.349291-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	998dc45c-bc70-492c-9105-fd5bd4f04f68	crear	\N	{"total": 21000, "number": 17, "payStatus": "pendiente", "skipKitchen": false}	\N
190	2026-12-04 23:09:15.318106-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	cobrar	\N	{"amount": 18000, "method": "efectivo"}	\N
191	2026-12-04 23:33:21.964396-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	998dc45c-bc70-492c-9105-fd5bd4f04f68	cobrar	\N	{"amount": 21000, "method": "efectivo"}	\N
192	2026-12-04 23:35:52.529394-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e7244c43-492b-4575-9480-60734e1467ed	crear	\N	{"total": 12000, "number": 18, "payStatus": "pendiente", "skipKitchen": false}	\N
193	2026-12-05 00:17:55.606994-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4433879f-121e-48b8-b992-ba8daf7deb72	crear	\N	{"total": 6000, "number": 19, "payStatus": "pendiente", "skipKitchen": false}	\N
194	2026-12-05 00:33:49.575304-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e7244c43-492b-4575-9480-60734e1467ed	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
195	2026-12-05 00:34:29.973447-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4433879f-121e-48b8-b992-ba8daf7deb72	cobrar	\N	{"amount": 6000, "method": "transferencia"}	\N
196	2026-12-05 00:34:42.913199-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4433879f-121e-48b8-b992-ba8daf7deb72	saltear-cocina	{"number": 19, "status": "nuevo"}	{"status": "listo"}	\N
197	2026-12-05 01:13:09.895098-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4f6e0118-d074-4f34-8dfa-1556ca381547	crear	\N	{"total": 4000, "number": 20, "payStatus": "pagado", "skipKitchen": false}	\N
198	2026-12-05 01:16:08.528757-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	145e7f9f-6748-4af2-8c4c-4001b1df3625	crear	\N	{"total": 6000, "number": 21, "payStatus": "pagado", "skipKitchen": true}	\N
199	2026-12-05 01:21:02.647342-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	cerrar	\N	{"diff": 8900, "status": "fuera", "counted": 162900, "expected": 154000}	La caja empezo con mas dinero de lo esperado
200	2026-12-05 04:13:49.603198-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	ec39ea1d-1e18-460c-9e3b-02929aa6e2cc	abrir	\N	{"businessDay": "2026-12-05", "openingCash": 0}	\N
201	2026-12-05 04:18:19.584183-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8e2c8dfb-255a-4df5-ba9f-2ec449d42f6e	crear	\N	{"total": 10000, "number": 1, "payStatus": "pagado", "skipKitchen": false}	\N
202	2026-12-05 04:39:11.934663-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	ec39ea1d-1e18-460c-9e3b-02929aa6e2cc	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 10000, "expected": 10000}	\N
203	2026-12-05 04:45:36.481307-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	8cae306e-979b-4278-bc79-1d282ecd67f3	abrir	\N	{"businessDay": "2026-12-05", "openingCash": 0}	\N
204	2026-12-05 04:45:44.205581-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	82529d94-7ec5-4986-96c1-b858b792466b	crear	\N	{"total": 15000, "number": 2, "payStatus": "pagado", "skipKitchen": false}	\N
205	2026-12-05 04:57:18.642797-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	8cae306e-979b-4278-bc79-1d282ecd67f3	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 15000, "expected": 15000}	\N
206	2026-12-05 12:17:08.178328-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	a67975cd-0315-42cc-8d89-b86be3844bf7	crear	\N	{"id": "a67975cd-0315-42cc-8d89-b86be3844bf7", "min": 4, "cost": 10000, "name": "carne hamburguesa", "unit": "kg", "stock": 20}	\N
207	2026-12-05 12:20:13.010367-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b5a686e1-c9d6-4dc2-990e-9004184dce6e	editar	{"id": "b5a686e1-c9d6-4dc2-990e-9004184dce6e", "min": 20, "cost": 750, "name": "Blend", "unit": "u", "stock": 50}	{"id": "b5a686e1-c9d6-4dc2-990e-9004184dce6e", "min": 20, "cost": 1000, "name": "Blend", "unit": "u", "stock": 50}	\N
208	2026-12-05 12:20:53.225799-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ffe57230-f715-48a8-8ba9-e60892ca79e8	editar	{"id": "ffe57230-f715-48a8-8ba9-e60892ca79e8", "name": "Burger cheddar comun", "price": 5000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger cheddar comun", "price": 5000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
209	2026-12-05 12:21:41.630123-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a00744fa-6e51-4114-b2a5-0d426ac00d97	editar	{"id": "a00744fa-6e51-4114-b2a5-0d426ac00d97", "name": "Medallon extra", "price": 1000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Medallon extra", "price": 1500, "prepMin": 10}	\N
210	2026-12-05 12:21:57.230711-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	borrar	\N	\N	\N
211	2026-12-05 12:22:03.99555-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	f01c87da-4a28-4367-91eb-af5b47551826	borrar	\N	\N	\N
212	2026-12-05 12:22:55.553859-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	94601575-bf18-4013-8b1b-3d284baf1dbb	borrar	\N	\N	\N
213	2026-12-05 12:27:57.710564-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	crear	\N	{"name": "Promo 2 muzza", "price": 15000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "218e27c6-21f8-487d-89f5-4428eef531cd", "components": [["0dd915ee-731a-4501-864c-84e94e349a3f", 2]]}	\N
245	2026-12-06 22:11:34.793341-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	bf043313-4f07-435d-9b94-cd948d926506	cobrar	\N	{"amount": 7500, "method": "transferencia"}	\N
214	2026-12-05 12:28:50.077819-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	f785d326-8e0b-4b3d-b959-0cf9f54a74df	crear	\N	{"name": "Promo 2 completas", "price": 12000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "218e27c6-21f8-487d-89f5-4428eef531cd", "components": [["df33e36a-51ce-4188-84a1-b78c448958b8", 2]]}	\N
215	2026-12-05 12:31:21.759677-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	71c2dae3-faaa-4956-b545-9a656ce19abd	editar	{"id": "71c2dae3-faaa-4956-b545-9a656ce19abd", "min": 4, "cost": 1500, "name": "Papa", "unit": "kg", "stock": 1}	{"id": "71c2dae3-faaa-4956-b545-9a656ce19abd", "min": 4, "cost": 1500, "name": "Papa", "unit": "kg", "stock": 20}	\N
216	2026-12-05 12:31:25.427221-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	3c142107-8b41-4e33-9b30-380e2073b9b5	editar	{"id": "3c142107-8b41-4e33-9b30-380e2073b9b5", "min": 1, "cost": 3000, "name": "Tomate", "unit": "kg", "stock": 0}	{"id": "3c142107-8b41-4e33-9b30-380e2073b9b5", "min": 1, "cost": 3000, "name": "Tomate", "unit": "kg", "stock": 10}	\N
217	2026-12-05 12:31:45.671455-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	3c142107-8b41-4e33-9b30-380e2073b9b5	editar	{"id": "3c142107-8b41-4e33-9b30-380e2073b9b5", "min": 1, "cost": 3000, "name": "Tomate", "unit": "kg", "stock": 10}	{"id": "3c142107-8b41-4e33-9b30-380e2073b9b5", "min": 1, "cost": 4000, "name": "Tomate", "unit": "kg", "stock": 10}	\N
218	2026-12-05 12:31:48.907289-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	c64db342-b7e6-456d-a071-0da2d8d19687	editar	{"id": "c64db342-b7e6-456d-a071-0da2d8d19687", "min": 0.05, "cost": 2000, "name": "Morron Rojo", "unit": "kg", "stock": 0}	{"id": "c64db342-b7e6-456d-a071-0da2d8d19687", "min": 0.05, "cost": 2000, "name": "Morron Rojo", "unit": "kg", "stock": 2}	\N
219	2026-12-05 12:31:51.224434-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b6e1a29f-a042-4426-bfe0-1535bdbc32c3	editar	{"id": "b6e1a29f-a042-4426-bfe0-1535bdbc32c3", "min": 0.2, "cost": 1500, "name": "Morron Verde", "unit": "kg", "stock": 0}	{"id": "b6e1a29f-a042-4426-bfe0-1535bdbc32c3", "min": 0.2, "cost": 1500, "name": "Morron Verde", "unit": "kg", "stock": 2}	\N
220	2026-12-05 12:32:23.600313-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	editar	{"id": "24a2471c-dbfa-4592-bcd4-5a8c02fa40b8", "min": 30, "cost": 200, "name": "Huevos", "unit": "u", "stock": 0}	{"id": "24a2471c-dbfa-4592-bcd4-5a8c02fa40b8", "min": 30, "cost": 200, "name": "Huevos", "unit": "u", "stock": 220}	\N
221	2026-12-05 19:53:04.284394-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	92a8f314-6d48-4fba-858a-3d2cee80fe37	abrir	\N	{"businessDay": "2026-12-05", "openingCash": 122400}	\N
222	2026-12-05 19:58:46.570497-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0dd915ee-731a-4501-864c-84e94e349a3f	editar	{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "name": "Pizza Muzza", "price": 9500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Muzza", "price": 10000, "prepMin": 10}	\N
223	2026-12-05 21:04:30.661235-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e159cae4-8ecd-4d65-bf93-104a76980912	crear	\N	{"total": 49996, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
224	2026-12-05 21:16:00.958304-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e159cae4-8ecd-4d65-bf93-104a76980912	cobrar	\N	{"amount": 49996, "method": "transferencia"}	\N
225	2026-12-05 22:05:14.80168-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b59b969f-fc02-462f-be24-d6b1ef642f2d	crear	\N	{"total": 15000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
226	2026-12-05 22:07:27.076547-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b59b969f-fc02-462f-be24-d6b1ef642f2d	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
227	2026-12-05 22:09:45.329267-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ece158db-dc77-406c-9830-a63d6cc9c123	crear	\N	{"total": 6996, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
228	2026-12-05 22:10:10.212193-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ece158db-dc77-406c-9830-a63d6cc9c123	cobrar	\N	{"amount": 6996, "method": "transferencia"}	\N
229	2026-12-05 22:29:13.650301-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f92cbd00-2544-426f-9dc5-7fd3df709cd1	crear	\N	{"total": 10000, "number": 6, "payStatus": "pagado", "skipKitchen": false}	\N
230	2026-12-05 22:52:10.541208-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e1d1af5c-726b-4900-af4a-07457ba53a29	crear	\N	{"total": 13992, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
231	2026-12-05 23:07:06.507728-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e1d1af5c-726b-4900-af4a-07457ba53a29	cobrar	\N	{"amount": 13992, "method": "efectivo"}	\N
232	2026-12-05 23:29:19.146703-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6eb7d0ec-6f55-46dd-8468-dc1b9ec331c8	crear	\N	{"total": 12000, "number": 8, "payStatus": "pendiente", "skipKitchen": false}	\N
233	2026-12-06 00:09:50.783281-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6eb7d0ec-6f55-46dd-8468-dc1b9ec331c8	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
234	2026-12-06 00:19:11.369291-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	962a86dd-c7c0-4f21-84dd-c02c59f6bb17	crear	\N	{"total": 24000, "number": 9, "payStatus": "pendiente", "skipKitchen": false}	\N
235	2026-12-06 00:31:48.681977-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	962a86dd-c7c0-4f21-84dd-c02c59f6bb17	cobrar	\N	{"amount": 24000, "method": "transferencia"}	\N
236	2026-12-06 00:48:54.269753-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6633ceeb-66cc-404e-8c9c-d4b1df211d97	crear	\N	{"total": 15000, "number": 10, "payStatus": "pendiente", "skipKitchen": false}	\N
237	2026-12-06 01:20:41.340091-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	3948437a-cf04-44c3-a41b-828fe5de2961	crear	\N	{"total": 4500, "number": 11, "payStatus": "pagado", "skipKitchen": false}	\N
238	2026-12-06 01:20:49.59896-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6633ceeb-66cc-404e-8c9c-d4b1df211d97	cobrar	\N	{"amount": 15000, "method": "efectivo"}	\N
239	2026-12-06 01:25:34.709264-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	92a8f314-6d48-4fba-858a-3d2cee80fe37	cerrar	\N	{"diff": 8, "status": "tolerancia", "counted": 177900, "expected": 177892}	\N
240	2026-12-06 19:49:17.625895-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	418658c4-1fc0-43d8-9147-9659ce4091ac	abrir	\N	{"businessDay": "2026-12-06", "openingCash": 25800}	\N
241	2026-12-06 21:29:10.55973-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4670a26c-d7f7-46d9-9174-cc9e42d841a6	crear	\N	{"total": 18000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
242	2026-12-06 21:30:11.824913-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4670a26c-d7f7-46d9-9174-cc9e42d841a6	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
243	2026-12-06 21:54:38.965583-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	bf043313-4f07-435d-9b94-cd948d926506	crear	\N	{"total": 7500, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
244	2026-12-06 22:00:29.640897-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	94d60b69-68ec-4fc8-bd84-e0f283a66aef	crear	\N	{"total": 12000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
246	2026-12-06 22:15:26.575024-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cb09444d-06c4-477c-9fdb-605ae193f013	crear	\N	{"total": 18000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
247	2026-12-06 22:28:16.042001-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	94d60b69-68ec-4fc8-bd84-e0f283a66aef	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
248	2026-12-06 23:13:00.671247-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	963fb84d-17e2-4770-a74d-59dacee5a4ea	crear	\N	{"total": 10000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
249	2026-12-06 23:14:38.682895-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	822198c9-d01d-4672-b07e-472b55d3e801	crear	\N	{"total": 26000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
250	2026-12-06 23:15:22.024772-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cb09444d-06c4-477c-9fdb-605ae193f013	cobrar	\N	{"amount": 18000, "method": "efectivo"}	\N
251	2026-12-06 23:32:56.221226-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	822198c9-d01d-4672-b07e-472b55d3e801	cobrar	\N	{"amount": 26000, "method": "transferencia"}	\N
252	2026-12-06 23:41:43.598325-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	5bafd64d-ca53-4a96-a39f-b559a59dd473	crear	\N	{"total": 12000, "number": 7, "payStatus": "pagado", "skipKitchen": false}	\N
253	2026-12-07 00:30:34.401973-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	963fb84d-17e2-4770-a74d-59dacee5a4ea	cobrar	\N	{"amount": 10000, "method": "transferencia"}	\N
254	2026-12-07 00:44:57.907108-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	82ca4b94-b384-4915-ac24-38ceea47f69b	crear	\N	{"total": 7500, "number": 8, "payStatus": "pagado", "skipKitchen": false}	\N
255	2026-12-07 00:55:08.867672-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a0d69563-38ac-4ad0-83f3-e314ee36bb40	crear	\N	{"total": 12000, "number": 9, "payStatus": "pagado", "skipKitchen": false}	\N
256	2026-12-07 01:14:47.957716-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	418658c4-1fc0-43d8-9147-9659ce4091ac	cerrar	\N	{"diff": 69100, "status": "fuera", "counted": 112900, "expected": 43800}	Las opciones no se configuraron bien al iniciar el turno
257	2026-12-07 18:57:54.780945-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	74b00c93-0505-4c7a-8207-55aee5f9baf5	crear	\N	{"id": "74b00c93-0505-4c7a-8207-55aee5f9baf5", "min": 30, "cost": 275, "name": "Papel Aluminio", "unit": "u", "stock": 150}	\N
258	2026-12-07 19:09:50.949129-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	80212a72-af92-4cd5-92bd-09165f651f94	crear	\N	{"id": "80212a72-af92-4cd5-92bd-09165f651f94", "min": 30, "cost": 90, "name": "Papel Estampado negro rojo", "unit": "u", "stock": 200}	\N
259	2026-12-07 19:11:09.465554-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "name": "Empanada Carne", "price": 1000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Carne", "price": 1000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
260	2026-12-07 19:13:35.687448-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	editar	{"id": "8bf1b8bb-59e7-4c96-a18d-fb2307594c9e", "name": "Lomo Completo", "price": 15000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "name": "Lomo Completo", "price": 15000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
261	2026-12-07 19:14:16.698448-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	editar	{"id": "a55c1d5a-b00e-42fd-8789-2c7f1846db5e", "name": "Empanada Jamon y Queso", "price": 1166, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Jamon y Queso", "price": 1166, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
262	2026-12-07 19:14:40.548041-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0dd915ee-731a-4501-864c-84e94e349a3f	editar	{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "name": "Pizza Muzza", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Muzza", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
263	2026-12-07 19:16:00.168271-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	0653a59f-a9e1-4f38-90bb-a00c8d58d3d3	crear	\N	{"id": "0653a59f-a9e1-4f38-90bb-a00c8d58d3d3", "min": 30, "cost": 50, "name": "caja papa chicas", "unit": "u", "stock": 200}	\N
264	2026-12-07 19:16:29.389635-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	c7a2d38d-6501-41e6-a1ed-23da96964462	editar	{"id": "c7a2d38d-6501-41e6-a1ed-23da96964462", "name": "Pizza Calabresa", "price": 12000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Calabresa", "price": 12000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
265	2026-12-07 19:16:45.299841-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	caabb037-f997-42b0-806d-1a1164fb1c32	editar	{"id": "caabb037-f997-42b0-806d-1a1164fb1c32", "name": "Pizza Fugazeta", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Fugazeta", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
266	2026-12-07 19:17:03.431375-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	c415e7c5-f88c-4134-a009-1572b475597a	editar	{"id": "c415e7c5-f88c-4134-a009-1572b475597a", "name": "Pizza Especial", "price": 14000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Especial", "price": 14000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
267	2026-12-07 19:17:34.230371-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	b351b284-9874-47a9-8805-451b10dc74bb	editar	{"id": "b351b284-9874-47a9-8805-451b10dc74bb", "name": "Pizza Napolitana", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Napolitana", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
268	2026-12-07 19:18:08.265885-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	43917f96-b967-4c4f-9678-1958394f3757	editar	{"id": "43917f96-b967-4c4f-9678-1958394f3757", "name": "Burger Comun", "price": 4500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger Comun", "price": 4500, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
269	2026-12-07 19:18:32.471906-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ffe57230-f715-48a8-8ba9-e60892ca79e8	editar	{"id": "ffe57230-f715-48a8-8ba9-e60892ca79e8", "name": "Burger cheddar comun", "price": 5000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger cheddar comun", "price": 5000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
270	2026-12-07 19:18:52.692877-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	df33e36a-51ce-4188-84a1-b78c448958b8	editar	{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "name": "Burger  Completa", "price": 7500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger  Completa", "price": 7500, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
271	2026-12-07 19:21:17.33961-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b50fe91a-2532-4f2d-b32c-7dd6f44e1369	editar	{"id": "b50fe91a-2532-4f2d-b32c-7dd6f44e1369", "min": 2, "cost": 7500, "name": "Carne", "unit": "kg", "stock": 2}	{"id": "b50fe91a-2532-4f2d-b32c-7dd6f44e1369", "min": 2, "cost": 7500, "name": "Carne", "unit": "kg", "stock": 4}	\N
272	2026-12-07 19:21:24.014054-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	0bc17d8a-ba4e-4228-88f1-49dcdcb85d9a	editar	{"id": "0bc17d8a-ba4e-4228-88f1-49dcdcb85d9a", "min": 10, "cost": 3000, "name": "Coca Cola", "unit": "l", "stock": 2}	{"id": "0bc17d8a-ba4e-4228-88f1-49dcdcb85d9a", "min": 10, "cost": 3000, "name": "Coca Cola", "unit": "l", "stock": 30}	\N
273	2026-12-07 19:24:10.849824-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	2a895bed-ed09-4f04-85c1-270ed19a7fc3	abrir	\N	{"businessDay": "2026-12-07", "openingCash": 10200}	\N
274	2026-12-07 20:59:27.615336-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cda4e1af-1efe-41cb-b276-eea3b911b9a7	crear	\N	{"total": 27000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
275	2026-12-07 21:11:03.300225-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e2cbff0b-cd95-4405-ab48-fafc59a2f76f	crear	\N	{"total": 12000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
276	2026-12-07 21:25:53.018531-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cda4e1af-1efe-41cb-b276-eea3b911b9a7	cobrar	\N	{"amount": 27000, "method": "transferencia"}	\N
277	2026-12-07 21:27:15.190789-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	crear	\N	{"total": 36996, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
278	2026-12-07 21:42:31.804599-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e2cbff0b-cd95-4405-ab48-fafc59a2f76f	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
279	2026-12-07 21:47:28.176898-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a5525f72-f442-481b-b284-13f626418b15	crear	\N	{"total": 15000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
280	2026-12-07 22:06:53.630438-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	crear	\N	{"total": 5500, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
281	2026-12-07 22:07:20.713469-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	cobrar	\N	{"amount": 36996, "method": "transferencia"}	\N
282	2026-12-07 22:30:40.122433-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a5525f72-f442-481b-b284-13f626418b15	cobrar	\N	{"amount": 15000, "method": "efectivo"}	\N
283	2026-12-07 22:31:11.429504-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	cobrar	\N	{"amount": 5500, "method": "efectivo"}	\N
284	2026-12-07 22:38:16.108992-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ad1a0c1e-c053-4bb0-8a65-db49eef61a7f	crear	\N	{"total": 15000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
285	2026-12-07 22:38:28.283471-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ad1a0c1e-c053-4bb0-8a65-db49eef61a7f	cancelar	{"total": 15000, "number": 6, "status": "nuevo", "payStatus": "pendiente"}	{"status": "cancelado", "refunded": 0, "stockReturned": true}	Cargado por error
286	2026-12-07 22:38:40.665145-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	725fc272-338c-4528-9028-b39124bc3653	crear	\N	{"total": 18000, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
287	2026-12-07 22:44:07.855618-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	db44257a-4652-4ebf-b2c4-cd861c5e0484	crear	\N	{"total": 15000, "number": 8, "payStatus": "pendiente", "skipKitchen": false}	\N
288	2026-12-07 22:55:20.269009-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	725fc272-338c-4528-9028-b39124bc3653	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
289	2026-12-07 23:07:21.036263-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	db44257a-4652-4ebf-b2c4-cd861c5e0484	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
290	2026-12-08 00:00:48.325578-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	2a74eeb1-ba1f-47a0-9967-56cd88b6f98a	crear	\N	{"total": 42000, "number": 9, "payStatus": "pendiente", "skipKitchen": false}	\N
291	2026-12-08 00:42:02.833388-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	0e50894c-5a51-4e54-90d6-b74470bb80f8	crear	\N	{"total": 5000, "number": 10, "payStatus": "pagado", "skipKitchen": false}	\N
292	2026-12-08 00:45:07.897973-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	2a74eeb1-ba1f-47a0-9967-56cd88b6f98a	cancelar	{"total": 42000, "number": 9, "status": "listo", "payStatus": "pendiente"}	{"status": "cancelado", "refunded": 0, "stockReturned": false}	Cargado por error
293	2026-12-08 00:45:43.384211-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	67360aaf-3ce8-4332-aeae-c17ba74d841f	crear	\N	{"total": 27000, "number": 11, "payStatus": "pagado", "skipKitchen": false}	\N
294	2026-12-08 00:45:52.159131-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	67360aaf-3ce8-4332-aeae-c17ba74d841f	saltear-cocina	{"number": 11, "status": "nuevo"}	{"status": "listo"}	\N
295	2026-12-08 00:52:27.728718-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ffe57230-f715-48a8-8ba9-e60892ca79e8	editar	{"id": "ffe57230-f715-48a8-8ba9-e60892ca79e8", "name": "Burger cheddar comun", "price": 5000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger cheddar comun", "price": 5000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
296	2026-12-08 00:54:08.272372-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	328ee2e9-b5ab-40d6-9c04-7234867e41ba	crear	\N	{"total": 18000, "number": 12, "payStatus": "pendiente", "skipKitchen": false}	\N
297	2026-12-08 01:04:42.457689-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	04cc0a39-e1e6-41df-8597-10c4b7b713e5	crear	\N	{"total": 15000, "number": 13, "payStatus": "pendiente", "skipKitchen": false}	\N
298	2026-12-08 01:04:54.032758-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	04cc0a39-e1e6-41df-8597-10c4b7b713e5	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
299	2026-12-08 01:08:01.204764-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	328ee2e9-b5ab-40d6-9c04-7234867e41ba	cobrar	\N	{"amount": 18000, "method": "efectivo"}	\N
300	2026-12-08 01:39:11.292648-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	2a895bed-ed09-4f04-85c1-270ed19a7fc3	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 92700, "expected": 92700}	\N
302	2026-12-08 21:36:15.870703-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	fb43e428-3eab-4093-ab30-ae6d482e890a	crear	\N	{"total": 12000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
303	2026-12-08 21:53:27.085741-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	fb43e428-3eab-4093-ab30-ae6d482e890a	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
304	2026-12-08 21:55:00.031115-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	fef93d94-5212-4220-9c0e-100fcbb44757	crear	\N	{"total": 3000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
305	2026-12-08 22:09:46.009763-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1802301d-5904-4e87-8b11-b97aefd3464c	crear	\N	{"total": 20000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
306	2026-12-08 22:18:49.60643-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	fef93d94-5212-4220-9c0e-100fcbb44757	cobrar	\N	{"amount": 3000, "method": "efectivo"}	\N
307	2026-12-08 22:37:27.310862-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1802301d-5904-4e87-8b11-b97aefd3464c	cobrar	\N	{"amount": 20000, "method": "transferencia"}	\N
308	2026-12-08 22:48:01.778352-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	df4f7c9e-7517-4a21-b3de-db0bd603dbe4	crear	\N	{"total": 10000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
309	2026-12-08 23:07:49.104087-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	df4f7c9e-7517-4a21-b3de-db0bd603dbe4	cobrar	\N	{"amount": 10000, "method": "transferencia"}	\N
310	2026-12-09 00:21:06.674505-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	064a63ce-4aed-438a-b42a-02f841b5b29a	crear	\N	{"total": 9000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
311	2026-12-09 00:29:18.432801-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6210b15c-c5d3-4bae-af75-1a5f20e19f8b	crear	\N	{"total": 12000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
312	2026-12-09 00:29:26.626491-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	452fdd5d-a50e-4253-92d5-16afbebc9d46	crear	\N	{"total": 4500, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
313	2026-12-09 00:34:18.38112-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	064a63ce-4aed-438a-b42a-02f841b5b29a	cobrar	\N	{"amount": 9000, "method": "efectivo"}	\N
314	2026-12-09 00:38:07.904717-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6210b15c-c5d3-4bae-af75-1a5f20e19f8b	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
315	2026-12-09 00:38:13.552368-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	452fdd5d-a50e-4253-92d5-16afbebc9d46	cobrar	\N	{"amount": 4500, "method": "efectivo"}	\N
316	2026-12-09 01:12:09.607211-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	9914558b-e169-403c-a286-d5126e8f02bd	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 28500, "expected": 28500}	\N
317	2026-12-09 19:48:51.446875-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	2372f475-cb01-420a-8e6e-2b00146f280a	abrir	\N	{"businessDay": "2026-12-09", "openingCash": 62400}	\N
318	2026-12-09 20:16:53.571953-03	3e48deac-9672-4089-8718-47eedb8b61fb	user	dfd21166-4e71-4f61-9129-395e69f772d8	cambiar PIN	\N	\N	cambiada por un administrador
319	2026-12-09 21:45:55.498623-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	36c8301e-a3c4-4f9f-9481-446e44e0e957	crear	\N	{"total": 15000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
320	2026-12-09 22:09:34.693239-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d94c246c-5990-48f9-9208-066ebc3e8e25	crear	\N	{"total": 31500, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
321	2026-12-09 22:10:44.591704-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	955c93f5-3537-4a98-a28e-7fea732e9214	crear	\N	{"total": 15000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
322	2026-12-09 22:18:58.407808-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d94c246c-5990-48f9-9208-066ebc3e8e25	cobrar	\N	{"amount": 31500, "method": "transferencia"}	\N
323	2026-12-09 22:19:09.614356-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	36c8301e-a3c4-4f9f-9481-446e44e0e957	cobrar	\N	{"amount": 15000, "method": "efectivo"}	\N
324	2026-12-09 22:19:18.282422-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	17c53375-0592-4140-9ee9-556c6f69aae5	crear	\N	{"total": 3000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
325	2026-12-09 22:25:35.992456-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	crear	\N	{"total": 22500, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
326	2026-12-09 22:33:44.570178-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	9aac3283-a5ad-4029-8b9d-52fd54314918	crear	\N	{"total": 12000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
327	2026-12-09 22:35:14.407262-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	955c93f5-3537-4a98-a28e-7fea732e9214	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
328	2026-12-09 22:35:22.615042-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	17c53375-0592-4140-9ee9-556c6f69aae5	cobrar	\N	{"amount": 3000, "method": "transferencia"}	\N
329	2026-12-09 22:38:01.294736-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	9aac3283-a5ad-4029-8b9d-52fd54314918	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
330	2026-12-09 22:44:34.109854-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6f954856-a1c2-461a-827a-dd05afffce56	crear	\N	{"total": 10000, "number": 7, "payStatus": "pagado", "skipKitchen": false}	\N
331	2026-12-09 22:45:44.096479-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	2b1e31c2-5b0b-4a78-a37c-8570d5a64300	crear	\N	{"total": 12000, "number": 8, "payStatus": "pendiente", "skipKitchen": false}	\N
332	2026-12-09 22:56:55.676335-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	cobrar	\N	{"amount": 22500, "method": "transferencia"}	\N
333	2026-12-09 23:06:46.018088-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	2b1e31c2-5b0b-4a78-a37c-8570d5a64300	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
334	2026-12-09 23:08:01.179014-03	3e48deac-9672-4089-8718-47eedb8b61fb	user	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	crear	\N	{"name": "Grimm", "role": "admin", "username": "grimm"}	\N
335	2026-12-09 23:10:49.947175-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	2372f475-cb01-420a-8e6e-2b00146f280a	cerrar	\N	{"diff": 1300, "status": "fuera", "counted": 90700, "expected": 89400}	Se gasto 700 de la caja para pagar pure de tomate
336	2026-12-09 23:13:13.689251-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	de9c5029-bdc7-4871-9fb8-b4576968947c	abrir	\N	{"businessDay": "2026-12-09", "openingCash": 95700}	\N
337	2026-12-09 23:34:23.301-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	ingredient	bcd88db0-50dc-4212-b198-8a3485f2463b	editar	{"id": "bcd88db0-50dc-4212-b198-8a3485f2463b", "min": 10, "cost": 2625, "name": "Bajo Cero", "unit": "l", "stock": 36}	{"id": "bcd88db0-50dc-4212-b198-8a3485f2463b", "min": 10, "cost": 2625, "name": "Bajo Cero", "unit": "l", "stock": 35}	\N
338	2026-12-10 00:56:40.689338-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	de9c5029-bdc7-4871-9fb8-b4576968947c	cerrar	\N	{"diff": -7000, "status": "fuera", "counted": 88700, "salidas": 0, "expected": 95700, "aEfectivo": 0, "aTransferencia": 0}	Los 2 le erramos el calculo con el erick, esta fue la plata con la que arranco la caja
339	2026-12-10 01:22:28.31197-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	1f84021b-df48-4c76-b634-966983d14209	abrir	\N	{"businessDay": "2026-12-10", "openingCash": 88700}	\N
340	2026-12-10 01:24:30.097734-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	45fa89b7-ed47-4c23-924f-b690b42ce455	crear	\N	{"total": 10000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
341	2026-12-10 01:25:59.575201-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	121df8c6-338c-4ac3-ba11-9f106f96af8a	crear	\N	{"total": 10000, "number": 2, "payStatus": "pagado", "skipKitchen": false}	\N
342	2026-12-10 01:29:03.024114-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	b65933bd-2828-46af-91cc-2243f4f51faf	crear	\N	{"total": 4000, "number": 3, "payStatus": "pagado", "skipKitchen": false}	\N
343	2026-12-10 01:29:07.603733-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	45fa89b7-ed47-4c23-924f-b690b42ce455	cobrar	\N	{"amount": 10000, "method": "efectivo"}	\N
344	2026-12-10 01:47:01.505399-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	d0a493ee-d6d5-48ab-b322-7846eb354798	crear	\N	{"total": 10000, "number": 4, "payStatus": "pagado", "skipKitchen": false}	\N
345	2026-12-10 02:06:39.383484-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	1f84021b-df48-4c76-b634-966983d14209	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 122700, "salidas": 0, "expected": 122700, "aEfectivo": 0, "aTransferencia": 0}	\N
346	2026-12-10 02:07:39.301904-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	d15b12cb-c63e-4281-82ae-004938d799ab	abrir	\N	{"businessDay": "2026-12-10", "openingCash": 0}	\N
347	2026-12-10 20:05:31.170215-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	d15b12cb-c63e-4281-82ae-004938d799ab	cerrar	\N	{"diff": 0, "status": "none", "counted": 0, "salidas": 0, "expected": 0, "aEfectivo": 0, "aTransferencia": 0}	\N
348	2026-12-10 20:06:02.003105-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	43a2d75c-06ac-49d5-b4c4-e89bd306c948	abrir	\N	{"businessDay": "2026-12-10", "openingCash": 126700}	\N
349	2026-12-10 20:11:59.309384-03	3e48deac-9672-4089-8718-47eedb8b61fb	user	dfd21166-4e71-4f61-9129-395e69f772d8	cambiar PIN	\N	\N	cambiada por un administrador
350	2026-12-10 21:48:35.328968-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	crear	\N	{"total": 24000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
351	2026-12-10 21:57:24.520446-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8540a30d-7344-44de-b8da-d1b3703c697a	crear	\N	{"total": 6000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
352	2026-12-10 22:10:09.143633-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	cobrar	\N	{"split": {"amount": 12000, "method": "transferencia"}, "amount": 24000, "method": "efectivo"}	\N
353	2026-12-10 22:15:45.429283-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8540a30d-7344-44de-b8da-d1b3703c697a	cobrar	\N	{"amount": 6000, "method": "efectivo"}	\N
354	2026-12-10 23:12:57.411282-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	01e17738-4812-4b47-8850-a0d3a1763424	crear	\N	{"total": 12000, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
355	2026-12-10 23:17:31.07612-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	01e17738-4812-4b47-8850-a0d3a1763424	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
356	2026-12-10 23:19:55.900587-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	43a2d75c-06ac-49d5-b4c4-e89bd306c948	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 156700, "salidas": 0, "expected": 156700, "aEfectivo": 0, "aTransferencia": 0}	\N
357	2026-12-10 23:23:16.362311-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	135ee06b-f817-493c-993f-cbaa5bcbfe4c	abrir	\N	{"businessDay": "2026-12-10", "openingCash": 144700}	\N
358	2026-12-10 23:38:09.242744-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	d15b12cb-c63e-4281-82ae-004938d799ab	corregir-salida	{"closedAt": "2026-12-10T23:05:31.170Z"}	{"closedAt": "2026-12-10T05:08:00.000Z"}	\N
359	2026-12-10 23:39:08.070567-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	1f84021b-df48-4c76-b634-966983d14209	corregir-salida	{"closedAt": "2026-12-10T05:06:39.383Z"}	{"closedAt": "2026-12-10T04:23:00.000Z"}	\N
360	2026-12-10 23:39:36.516283-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	d15b12cb-c63e-4281-82ae-004938d799ab	corregir-salida	{"closedAt": "2026-12-10T05:08:00.000Z"}	{"closedAt": "2026-12-10T07:08:00.000Z"}	\N
361	2026-12-10 23:45:38.738655-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	menu_item	b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e	crear	\N	{"cost": null, "name": "Gratinada Extra", "price": 1000, "stock": null, "active": true, "recipe": [["d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5", 30]], "kitchen": true, "prepMin": 3, "categoryId": "11111111-1111-4111-8111-000000000002", "components": []}	\N
362	2026-12-10 23:46:09.487708-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	menu_item	802ebc33-1123-4df5-81cd-42bfb009b28a	editar	{"id": "802ebc33-1123-4df5-81cd-42bfb009b28a", "cost": null, "name": "Gaseosa Coca Cola", "price": 4000, "stock": null, "active": true, "kitchen": false, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Gaseosa Coca Cola", "price": 4000, "prepMin": 1}	\N
363	2026-12-10 23:46:13.720896-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	menu_item	eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d	editar	{"id": "eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d", "cost": null, "name": "Gaseosa Sprite", "price": 4000, "stock": null, "active": true, "kitchen": false, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000003"}	{"cat": "11111111-1111-4111-8111-000000000003", "name": "Gaseosa Sprite", "price": 4000, "prepMin": 1}	\N
364	2026-12-10 23:46:25.531424-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	menu_item	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	editar	{"id": "a55c1d5a-b00e-42fd-8789-2c7f1846db5e", "cost": null, "name": "Empanada Jamon y Queso", "price": 1166, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Jamon y Queso", "price": 1166, "prepMin": 3}	\N
365	2026-12-10 23:46:32.676275-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	menu_item	0dd915ee-731a-4501-864c-84e94e349a3f	editar	{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "cost": null, "name": "Pizza Muzza", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Muzza", "price": 10000, "prepMin": 15}	\N
366	2026-12-10 23:46:40.041063-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	menu_item	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	editar	{"id": "8bf1b8bb-59e7-4c96-a18d-fb2307594c9e", "cost": null, "name": "Lomo Completo", "price": 15000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "name": "Lomo Completo", "price": 15000, "prepMin": 20}	\N
367	2026-12-10 23:48:07.676929-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	menu_item	b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e	editar	{"id": "b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e", "cost": null, "name": "Gratinada Extra", "price": 1000, "stock": null, "active": true, "kitchen": true, "prep_min": 3, "category_id": "11111111-1111-4111-8111-000000000002"}	{"cat": "11111111-1111-4111-8111-000000000002", "name": "Gratinada Extra", "price": 500, "prepMin": 3}	\N
368	2026-12-10 23:48:34.212456-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	15e8da6b-a952-4179-8bb1-1077b208d78a	crear	\N	{"total": 3000, "number": 8, "payStatus": "pagado", "skipKitchen": false}	\N
469	2026-12-13 18:19:24.459398-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	54833be7-59e6-4354-a95d-e792a109818d	abrir	\N	{"businessDay": "2026-12-13", "openingCash": 146300}	\N
369	2026-12-10 23:50:06.720475-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	15e8da6b-a952-4179-8bb1-1077b208d78a	cancelar	{"total": 3000, "number": 8, "status": "nuevo", "payStatus": "pagado"}	{"status": "cancelado", "refunded": 3000, "stockReturned": true}	Cargado por error
370	2026-12-10 23:50:14.620124-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	8a6cddd4-5f0b-4e30-9fd3-2f074598184d	crear	\N	{"total": 3000, "number": 9, "payStatus": "pendiente", "skipKitchen": false}	\N
371	2026-12-11 00:00:04.135826-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	8a6cddd4-5f0b-4e30-9fd3-2f074598184d	cobrar	\N	{"amount": 3000, "method": "qr"}	\N
372	2026-12-11 00:21:31.910081-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	76521f71-7360-4560-a77e-dd8494d397b7	crear	\N	{"total": 10000, "number": 10, "payStatus": "pendiente", "skipKitchen": false}	\N
373	2026-12-11 00:28:57.60451-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	76521f71-7360-4560-a77e-dd8494d397b7	cobrar	\N	{"split": {"amount": 5000, "method": "transferencia"}, "amount": 10000, "method": "efectivo"}	\N
374	2026-12-11 00:39:52.731551-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	e4495f64-59d2-48ff-aa66-cb268c1c7e02	crear	\N	{"total": 3500, "number": 11, "payStatus": "pagado", "skipKitchen": false}	\N
375	2026-12-11 00:55:32.491902-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	cash_move	80482194-9b31-4cf2-8c27-2a565f0c524f	salida	\N	{"amount": 16000, "source": "efectivo"}	Pago a Cajero grimm
376	2026-12-11 00:58:09.874178-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	135ee06b-f817-493c-993f-cbaa5bcbfe4c	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 133700, "salidas": 16000, "expected": 133700, "aEfectivo": 0, "aTransferencia": 0}	\N
377	2026-12-11 19:56:50.552912-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	b4f3db2a-fdc1-4083-af19-c4096c8bff83	abrir	\N	{"businessDay": "2026-12-11", "openingCash": 133700}	\N
378	2026-12-11 19:58:52.409934-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	d9416b09-d9b8-4dec-8868-036a59bcff26	salida	\N	{"amount": 22000, "source": "efectivo"}	bolsa de papa
379	2026-12-11 21:41:04.5233-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	9748f6e3-c96d-467c-92b5-7e8051c5d7f0	crear	\N	{"total": 3000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
380	2026-12-11 21:44:09.219826-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	9748f6e3-c96d-467c-92b5-7e8051c5d7f0	cobrar	\N	{"amount": 3000, "method": "transferencia"}	\N
381	2026-12-11 21:47:23.706998-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e	editar	{"id": "b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e", "cost": null, "name": "Gratinada Extra", "price": 500, "stock": null, "active": true, "kitchen": true, "prep_min": 3, "category_id": "11111111-1111-4111-8111-000000000002"}	{"cat": "11111111-1111-4111-8111-000000000002", "name": "Gratinada Extra", "price": 1000, "prepMin": 3}	\N
382	2026-12-11 22:13:15.385177-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e09010d3-f836-404e-8021-95b2b01c045c	crear	\N	{"total": 4000, "number": 2, "payStatus": "pagado", "skipKitchen": false}	\N
383	2026-12-11 23:07:06.393833-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e5061624-69b4-4ca7-bf4e-ac97e55c6ad1	crear	\N	{"total": 24000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
384	2026-12-11 23:07:55.378065-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e5061624-69b4-4ca7-bf4e-ac97e55c6ad1	cancelar	{"total": 24000, "number": 3, "status": "preparando", "payStatus": "pendiente"}	{"status": "cancelado", "refunded": 0, "stockReturned": false}	Cargado por error
385	2026-12-11 23:08:30.818754-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	bd4fff78-4fa4-46e3-b372-f94e650b743d	crear	\N	{"total": 24996, "number": 4, "payStatus": "pagado", "skipKitchen": false}	\N
386	2026-12-11 23:09:31.097705-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1ac6e6eb-9d7f-4e60-9b3e-4d1988e0dd98	crear	\N	{"total": 2500, "number": 5, "payStatus": "pagado", "skipKitchen": false}	\N
387	2026-12-12 00:45:50.549087-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	b4f3db2a-fdc1-4083-af19-c4096c8bff83	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 133200, "salidas": 22000, "expected": 133200, "aEfectivo": 0, "aTransferencia": 0}	\N
420	2026-12-12 19:52:39.983987-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	5f7fd083-0ac2-4966-8da4-9a96319c3db2	abrir	\N	{"businessDay": "2026-12-12", "openingCash": 132200}	\N
421	2026-12-12 20:15:13.282627-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	120c2e65-12e2-4214-815e-6981c4b54bf0	salida	\N	{"amount": 7800, "source": "efectivo"}	compra de jamon
422	2026-12-12 21:35:31.605863-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	35c8e056-1d46-47dd-9856-c92dc93fe84d	crear	\N	{"total": 10000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
423	2026-12-12 21:39:29.348234-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	dfd1db6d-9eff-4f70-8e91-743a27493d9e	crear	\N	{"total": 4000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
424	2026-12-12 22:00:50.995971-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	dfd1db6d-9eff-4f70-8e91-743a27493d9e	cobrar	\N	{"amount": 4000, "method": "transferencia"}	\N
425	2026-12-12 22:00:57.798286-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	35c8e056-1d46-47dd-9856-c92dc93fe84d	cobrar	\N	{"amount": 10000, "method": "transferencia"}	\N
426	2026-12-12 22:01:10.757238-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	74559d8f-5bea-448b-955e-f7a365f3635c	crear	\N	{"total": 27000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
427	2026-12-12 22:11:18.456645-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	eb3e4fb8-b2af-4a22-ae4b-782849b379e1	crear	\N	{"total": 12000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
428	2026-12-12 22:25:21.00217-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	74559d8f-5bea-448b-955e-f7a365f3635c	cobrar	\N	{"amount": 27000, "method": "transferencia"}	\N
429	2026-12-12 22:32:44.752272-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	eb3e4fb8-b2af-4a22-ae4b-782849b379e1	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
430	2026-12-12 22:37:35.764229-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	bccd9e8e-0607-444e-be63-914cc665d551	crear	\N	{"total": 12000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
431	2026-12-12 22:44:03.848024-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	bccd9e8e-0607-444e-be63-914cc665d551	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
432	2026-12-12 22:44:18.949001-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e477cb5f-6220-4a8f-bb7f-fab47c7301da	crear	\N	{"total": 12000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
433	2026-12-12 23:00:30.130773-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e477cb5f-6220-4a8f-bb7f-fab47c7301da	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
434	2026-12-12 23:08:17.936144-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	baac8f73-8969-4e03-bf8a-82af050016d8	salida	\N	{"amount": 5600, "source": "efectivo"}	pan de burguer
435	2026-12-12 23:29:15.99149-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	06f4b7fc-a937-48a3-8e17-9854d92fac0b	crear	\N	{"total": 4000, "number": 7, "payStatus": "pagado", "skipKitchen": false}	\N
436	2026-12-13 00:51:04.226628-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	5f7fd083-0ac2-4966-8da4-9a96319c3db2	cerrar	\N	{"diff": -500, "status": "tolerancia", "counted": 134300, "salidas": 13400, "expected": 134800, "aEfectivo": 0, "aTransferencia": 0}	\N
470	2026-12-13 18:37:46.891639-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	1357932a-e3f9-4967-8052-1b2fadd4c69b	salida	\N	{"amount": 7600, "source": "efectivo"}	aceite
471	2026-12-13 20:38:50.718575-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	631b673c-532d-4c05-af20-2fd8b0522ed2	crear	\N	{"total": 18000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
472	2026-12-13 21:02:01.196464-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	631b673c-532d-4c05-af20-2fd8b0522ed2	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
473	2026-12-13 21:11:17.297624-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	32855c04-4111-45ae-b349-8b03fd8d69b3	crear	\N	{"total": 18000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
474	2026-12-13 21:42:22.348271-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	53c85d68-e74d-4cd2-aeb7-31bc8c8103b6	crear	\N	{"total": 12000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
475	2026-12-13 22:08:51.172615-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	32855c04-4111-45ae-b349-8b03fd8d69b3	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
476	2026-12-13 22:28:24.506991-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	crear	\N	{"total": 19000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
477	2026-12-13 22:30:18.61373-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	cobrar	\N	{"amount": 19000, "method": "efectivo"}	\N
478	2026-12-13 22:43:37.596375-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	53c85d68-e74d-4cd2-aeb7-31bc8c8103b6	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
479	2026-12-13 22:43:49.043741-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a8125829-6595-4eb9-b6a9-26d3739aa247	crear	\N	{"total": 4500, "number": 5, "payStatus": "pagado", "skipKitchen": false}	\N
480	2026-12-13 22:48:38.697022-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	84d52609-3f10-4757-b186-310fc5275a58	crear	\N	{"total": 4500, "number": 6, "payStatus": "pagado", "skipKitchen": false}	\N
481	2026-12-13 22:57:25.616235-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7895f1f3-21a8-4677-b1b2-cb97c8d3ed9d	crear	\N	{"total": 9000, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
482	2026-12-13 23:13:30.345533-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7895f1f3-21a8-4677-b1b2-cb97c8d3ed9d	cancelar	{"total": 9000, "number": 7, "status": "listo", "payStatus": "pendiente"}	{"status": "cancelado", "refunded": 0, "stockReturned": false}	Cargado por error
483	2026-12-13 23:13:45.412254-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a065fa4d-631f-4a06-9b34-6c503b48a73b	crear	\N	{"total": 10000, "number": 8, "payStatus": "pagado", "skipKitchen": false}	\N
484	2026-12-13 23:13:49.397906-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a065fa4d-631f-4a06-9b34-6c503b48a73b	saltear-cocina	{"number": 8, "status": "nuevo"}	{"status": "listo"}	\N
485	2026-12-14 00:11:24.34521-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	54833be7-59e6-4354-a95d-e792a109818d	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 162200, "salidas": 7600, "expected": 162200, "aEfectivo": 0, "aTransferencia": 0}	\N
486	2026-12-14 00:13:41.776824-03	3e48deac-9672-4089-8718-47eedb8b61fb	user	3e3a3756-f5f3-4d77-8405-025f194cc5f9	crear	\N	{"name": "Euge", "role": "admin", "username": "euge"}	\N
519	2026-12-14 20:08:05.91377-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	shift	0eef58a6-7753-4966-a4ed-83ba969a11ce	abrir	\N	{"businessDay": "2026-12-14", "openingCash": 162200}	\N
520	2026-12-14 20:08:31.883746-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	6251fe5c-3a42-4afe-a6df-dcbd0942eaf7	crear	\N	{"total": 17000, "number": 1, "payStatus": "pagado", "skipKitchen": false}	\N
521	2026-12-14 20:08:43.979662-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	a61a5c2d-8c53-4c9f-a813-e6d5a1ff9680	crear	\N	{"total": 15000, "number": 2, "payStatus": "pagado", "skipKitchen": false}	\N
522	2026-12-14 20:08:51.404795-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	a61a5c2d-8c53-4c9f-a813-e6d5a1ff9680	saltear-cocina	{"number": 2, "status": "nuevo"}	{"status": "listo"}	\N
523	2026-12-14 20:09:54.434623-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	cash_move	87f243ba-c7ec-4a58-9472-2472f95be415	salida	\N	{"amount": 3000, "source": "efectivo"}	limon y albahaca
524	2026-12-14 22:51:42.671781-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	shift	0eef58a6-7753-4966-a4ed-83ba969a11ce	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 191200, "salidas": 3000, "expected": 191200, "aEfectivo": 0, "aTransferencia": 0}	\N
557	2026-12-15 20:00:27.744821-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	shift	cffe9164-cbd0-4d06-89b3-e55e5bcc6d50	abrir	\N	{"businessDay": "2026-12-15", "openingCash": 0}	\N
558	2026-12-15 20:03:32.109091-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	shift	cffe9164-cbd0-4d06-89b3-e55e5bcc6d50	cerrar	\N	{"diff": 0, "status": "none", "counted": 0, "salidas": 0, "expected": 0, "aEfectivo": 0, "aTransferencia": 0}	\N
559	2026-12-15 20:11:37.091672-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	shift	c543d24c-fdf8-4a11-b2b4-d77da18d5425	abrir	\N	{"businessDay": "2026-12-15", "openingCash": 191200}	\N
560	2026-12-15 20:14:06.002652-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	cash_move	9a1b5029-895a-4cb6-ac79-1e5d7fb69070	salida	\N	{"amount": 39000, "source": "efectivo"}	la quebrada ( 2 harinas 0000)
561	2026-12-15 20:15:16.042633-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	cash_move	84da3e88-3cc9-41e9-bca0-6398314eddc2	salida	\N	{"amount": 60558, "source": "efectivo"}	valdez ( 500g queso barra, 500g panceta, 500g jamon, 500g cheddar, 1 pieza mozz)
562	2026-12-15 20:15:40.176221-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	cash_move	57c46913-0ca7-40b5-89ca-4516bf45984e	salida	\N	{"amount": 34500, "source": "efectivo"}	2,5 kg manteca
563	2026-12-15 20:16:36.262986-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	984f6385-c6d0-4b92-8c9e-b7ba62f01845	crear	\N	{"total": 9000, "number": 1, "payStatus": "pagado", "skipKitchen": false}	\N
564	2026-12-15 20:18:47.847969-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	c8fa324e-7578-4c25-a6bd-468dc872e9a6	crear	\N	{"total": 5000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
565	2026-12-15 21:08:16.494594-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	c8fa324e-7578-4c25-a6bd-468dc872e9a6	cobrar	\N	{"amount": 5000, "method": "efectivo"}	\N
566	2026-12-15 22:11:06.282154-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	9e42edb6-1332-4613-aad3-a37fd9e11a01	crear	\N	{"total": 24000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
567	2026-12-15 22:22:14.117182-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	4fad658a-d053-4f79-b3aa-e69674008c67	crear	\N	{"total": 9000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
568	2026-12-15 22:29:39.690829-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	29012bd6-5a86-4b76-a19c-5e8c257fc5cf	crear	\N	{"total": 18000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
569	2026-12-15 22:45:20.893532-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	4fad658a-d053-4f79-b3aa-e69674008c67	cobrar	\N	{"amount": 9000, "method": "transferencia"}	\N
570	2026-12-15 23:08:15.243515-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	29012bd6-5a86-4b76-a19c-5e8c257fc5cf	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
571	2026-12-15 23:22:01.096431-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	9e42edb6-1332-4613-aad3-a37fd9e11a01	cobrar	\N	{"amount": 24000, "method": "efectivo"}	\N
829	2026-12-25 23:01:07.485646-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8ee424ec-ee8d-404d-854a-cc528a2226b0	cobrar	\N	{"amount": 30000, "method": "transferencia"}	\N
572	2026-12-15 23:24:29.930027-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	crear	\N	{"total": 12500, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
573	2026-12-15 23:25:05.926957-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	b60880ca-6408-4bf7-bd39-1f6ba6d07fe2	crear	\N	{"total": 4000, "number": 7, "payStatus": "pagado", "skipKitchen": false}	\N
574	2026-12-15 23:39:50.907788-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	cobrar	\N	{"amount": 12500, "method": "transferencia"}	\N
575	2026-12-16 00:03:55.305635-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	ff973a9f-9e5c-4526-83da-5eff7bd94efd	crear	\N	{"total": 5000, "number": 8, "payStatus": "pendiente", "skipKitchen": false}	\N
576	2026-12-16 00:04:58.469658-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	order	ff973a9f-9e5c-4526-83da-5eff7bd94efd	cobrar	\N	{"amount": 5000, "method": "transferencia"}	\N
577	2026-12-16 00:51:27.295403-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	shift	c543d24c-fdf8-4a11-b2b4-d77da18d5425	cerrar	\N	{"diff": 58, "status": "tolerancia", "counted": 99200, "salidas": 134058, "expected": 99142, "aEfectivo": 0, "aTransferencia": 0}	\N
578	2026-12-16 20:00:54.528501-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	abrir	\N	{"businessDay": "2026-12-16", "openingCash": 103200}	\N
579	2026-12-16 20:34:36.413419-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6826efce-30da-40ad-97dd-104e75152c1e	crear	\N	{"total": 15000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
580	2026-12-16 20:38:17.904352-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d5fd97f9-bfb9-47bd-8592-06da415d40a7	crear	\N	{"total": 12000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
581	2026-12-16 20:39:29.122676-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	0d25f596-33e1-4f9a-a64b-70c18f8a642f	crear	\N	{"total": 3000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
582	2026-12-16 20:39:35.010785-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d5fd97f9-bfb9-47bd-8592-06da415d40a7	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
583	2026-12-16 20:43:02.733653-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	6826efce-30da-40ad-97dd-104e75152c1e	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
584	2026-12-16 20:43:09.513362-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	0d25f596-33e1-4f9a-a64b-70c18f8a642f	cobrar	\N	{"amount": 3000, "method": "transferencia"}	\N
585	2026-12-16 21:03:44.489788-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	72045ccd-4e77-44be-bc37-4b4eb0115143	crear	\N	{"total": 15996, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
586	2026-12-16 21:43:27.048757-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	72045ccd-4e77-44be-bc37-4b4eb0115143	cobrar	\N	{"amount": 15996, "method": "transferencia"}	\N
587	2026-12-16 22:08:39.992026-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b29b450c-9f8f-4229-add3-974058ff208f	crear	\N	{"total": 24000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
588	2026-12-16 22:09:48.990667-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	2135df51-18e6-4499-8427-3dfcf64c0a1e	crear	\N	{"total": 9000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
589	2026-12-16 22:12:30.081034-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	43f82a76-37c7-43ce-a7d3-2b2e9a6b3cce	crear	\N	{"total": 15000, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
590	2026-12-16 22:12:37.383437-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b29b450c-9f8f-4229-add3-974058ff208f	cobrar	\N	{"amount": 24000, "method": "transferencia"}	\N
591	2026-12-16 22:48:18.200333-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	2135df51-18e6-4499-8427-3dfcf64c0a1e	cobrar	\N	{"split": {"amount": 2500, "method": "transferencia"}, "amount": 9000, "method": "efectivo"}	\N
592	2026-12-16 22:48:24.751615-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	43f82a76-37c7-43ce-a7d3-2b2e9a6b3cce	cobrar	\N	{"amount": 15000, "method": "efectivo"}	\N
593	2026-12-16 23:46:02.136043-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e237e7c4-eb0e-4b87-88ee-1cbd0879d4a7	crear	\N	{"total": 12000, "number": 8, "payStatus": "pendiente", "skipKitchen": false}	\N
594	2026-12-16 23:47:58.718072-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e237e7c4-eb0e-4b87-88ee-1cbd0879d4a7	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
595	2026-12-16 23:54:03.716082-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 136700, "salidas": 0, "expected": 136700, "aEfectivo": 0, "aTransferencia": 0}	\N
596	2026-12-17 20:20:24.340457-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	23c5e451-4292-45e7-b8f1-9f7c20d78d20	abrir	\N	{"businessDay": "2026-12-17", "openingCash": 144200}	\N
597	2026-12-17 22:06:13.596561-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	34c58b32-b96a-466b-8ffa-85d65784d2c1	crear	\N	{"total": 12000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
598	2026-12-17 22:08:04.468993-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4077ea6e-0804-4f2a-bdfd-5f578684c073	crear	\N	{"total": 3498, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
599	2026-12-17 22:08:14.271212-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	34c58b32-b96a-466b-8ffa-85d65784d2c1	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
600	2026-12-17 22:08:18.605314-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4077ea6e-0804-4f2a-bdfd-5f578684c073	cobrar	\N	{"amount": 3498, "method": "efectivo"}	\N
601	2026-12-17 22:18:04.225237-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	0b08c158-3bdc-432d-9c27-3e92d7854e4f	crear	\N	{"total": 19000, "number": 3, "payStatus": "pagado", "skipKitchen": false}	\N
602	2026-12-17 22:23:45.050148-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7014df08-f643-4ae7-8c83-ec461936ae69	crear	\N	{"total": 12000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
603	2026-12-17 23:34:40.380008-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	2c33519d-4432-4802-a161-337784273c6d	salida	\N	{"amount": 30000, "source": "efectivo"}	gas
604	2026-12-17 23:42:13.385675-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ff5c0ade-fdb6-4ba2-b35f-a9ee52c7ce98	crear	\N	{"total": 9000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
605	2026-12-17 23:42:18.172025-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7014df08-f643-4ae7-8c83-ec461936ae69	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
606	2026-12-18 00:02:58.376703-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ff5c0ade-fdb6-4ba2-b35f-a9ee52c7ce98	cobrar	\N	{"amount": 9000, "method": "transferencia"}	\N
607	2026-12-18 00:13:21.047151-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	23c5e451-4292-45e7-b8f1-9f7c20d78d20	cerrar	\N	{"diff": 1502, "status": "fuera", "counted": 131200, "salidas": 30000, "expected": 129698, "aEfectivo": 0, "aTransferencia": 0}	envio
608	2026-12-18 20:13:08.729632-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	abrir	\N	{"businessDay": "2026-12-18", "openingCash": 131700}	\N
609	2026-12-18 20:13:36.011354-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	900f2e48-68dd-4532-9e11-d6f988737c47	salida	\N	{"amount": 88000, "source": "efectivo"}	papa, huevo, pan rayado, levadura
610	2026-12-18 20:29:43.627446-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	479645fe-65f3-466a-8125-37a1c33b79fd	crear	\N	{"id": "479645fe-65f3-466a-8125-37a1c33b79fd", "min": 0, "cost": 1000, "name": "Milanesa de Pollo", "unit": "u", "stock": 38}	\N
611	2026-12-18 20:31:28.61707-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	7c565a88-1db3-459d-9459-78dc08c1d559	crear	\N	{"id": "7c565a88-1db3-459d-9459-78dc08c1d559", "min": 0, "cost": 1500, "name": "lomo de pollo de mila", "unit": "u", "stock": 5}	\N
612	2026-12-18 20:32:49.928772-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	82d6c32c-5066-4bb5-b27b-9460f4cd7485	crear	\N	{"id": "82d6c32c-5066-4bb5-b27b-9460f4cd7485", "min": 0, "cost": 10000, "name": "Carne de Pollo", "unit": "kg", "stock": 3}	\N
613	2026-12-18 20:35:03.728164-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	b5a686e1-c9d6-4dc2-990e-9004184dce6e	editar	{"id": "b5a686e1-c9d6-4dc2-990e-9004184dce6e", "min": 20, "cost": 1000, "name": "Blend", "unit": "u", "stock": 50}	{"id": "b5a686e1-c9d6-4dc2-990e-9004184dce6e", "min": 20, "cost": 1500, "name": "Blend", "unit": "u", "stock": 50}	\N
614	2026-12-18 20:36:26.987885-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	7c565a88-1db3-459d-9459-78dc08c1d559	borrar	\N	\N	\N
615	2026-12-18 20:36:42.133547-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	97907cbe-a9e2-4051-be92-a695d7b91a69	crear	\N	{"id": "97907cbe-a9e2-4051-be92-a695d7b91a69", "min": 0, "cost": 1500, "name": "Lomo de pollo", "unit": "u", "stock": 5}	\N
616	2026-12-18 20:36:59.265457-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	editar	{"id": "8bf1b8bb-59e7-4c96-a18d-fb2307594c9e", "cost": null, "name": "Lomo Completo", "price": 15000, "stock": null, "active": true, "kitchen": true, "prep_min": 20, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "cost": null, "name": "Lomo Completo carne", "price": 15000, "stock": null, "active": true, "kitchen": true, "prepMin": 20, "components": []}	\N
617	2026-12-18 20:38:14.427057-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	crear	\N	{"cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "recipe": [["51bcfd37-35db-4111-b763-c990af473ed5", 1], ["2bb4fde0-dfc8-4fa3-92b9-d232412642a7", 1], ["97907cbe-a9e2-4051-be92-a695d7b91a69", 1]], "kitchen": true, "prepMin": 10, "categoryId": "07a10911-d1e8-4490-8da7-736ac1d5385a", "components": []}	\N
618	2026-12-18 20:40:13.864399-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	editar	{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
619	2026-12-18 20:41:14.871599-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	editar	{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
620	2026-12-18 20:41:53.257125-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	editar	{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
621	2026-12-18 20:42:25.143597-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	editar	{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
622	2026-12-18 20:43:08.199976-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	editar	{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "cost": null, "name": "Lomo Pollo", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "name": "Lomo Pollo", "price": 12000, "prepMin": 10}	\N
623	2026-12-18 20:44:27.925657-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	87f3696e-0486-491d-a100-2699af30db74	crear	\N	{"cost": null, "name": "Sandwich de Mila", "price": 10000, "stock": null, "active": true, "recipe": [["51bcfd37-35db-4111-b763-c990af473ed5", 1], ["479645fe-65f3-466a-8125-37a1c33b79fd", 1], ["2bb4fde0-dfc8-4fa3-92b9-d232412642a7", 1], ["ae548a63-9f92-49f3-835d-416ff63e3454", 100]], "kitchen": true, "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001", "components": []}	\N
624	2026-12-18 20:45:25.137564-03	3e48deac-9672-4089-8718-47eedb8b61fb	category	8d210f7c-894b-45b8-aaaa-aa3f75ca294a	crear	\N	{"id": "8d210f7c-894b-45b8-aaaa-aa3f75ca294a", "icon": "sparkle", "sort": 8, "label": "Sandwich"}	\N
625	2026-12-18 20:47:43.912071-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	87f3696e-0486-491d-a100-2699af30db74	editar	{"id": "87f3696e-0486-491d-a100-2699af30db74", "cost": null, "name": "Sandwich de Mila", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "cost": null, "name": "Sandwich de Mila", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
626	2026-12-18 20:49:43.178711-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	87f3696e-0486-491d-a100-2699af30db74	editar	{"id": "87f3696e-0486-491d-a100-2699af30db74", "cost": null, "name": "Sandwich de Mila", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "8d210f7c-894b-45b8-aaaa-aa3f75ca294a", "cost": null, "name": "Sandwich de Mila", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
627	2026-12-18 21:06:16.458198-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d8f974eb-03b6-473c-a9e3-55cb3293577f	crear	\N	{"total": 15000, "number": 1, "payStatus": "pagado", "skipKitchen": false}	\N
628	2026-12-18 21:06:19.327583-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d8f974eb-03b6-473c-a9e3-55cb3293577f	saltear-cocina	{"number": 1, "status": "nuevo"}	{"status": "listo"}	\N
629	2026-12-18 21:38:38.583061-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	29289eca-0f95-4ce5-b9f7-d67b4bcccd8c	crear	\N	{"total": 9000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
630	2026-12-18 21:41:26.529401-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	74f899d7-ed10-450e-a459-352324fa8c33	crear	\N	{"total": 15000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
631	2026-12-18 21:50:40.092026-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	17a03d6f-dea4-4afc-9bcc-efab8cc5ff8e	crear	\N	{"total": 60000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
632	2026-12-18 21:55:39.232004-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a1de9e0f-6ec0-4d07-a671-167ee1b46099	crear	\N	{"total": 12000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
633	2026-12-18 22:01:23.373577-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b8d72463-c0a6-4c71-a27b-1218a2336174	crear	\N	{"total": 9000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
634	2026-12-18 22:03:32.190762-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	29289eca-0f95-4ce5-b9f7-d67b4bcccd8c	cobrar	\N	{"amount": 9000, "method": "transferencia"}	\N
635	2026-12-18 22:03:36.609538-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	74f899d7-ed10-450e-a459-352324fa8c33	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
636	2026-12-18 22:05:08.217629-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a1de9e0f-6ec0-4d07-a671-167ee1b46099	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
637	2026-12-18 22:05:15.458509-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	17a03d6f-dea4-4afc-9bcc-efab8cc5ff8e	cobrar	\N	{"amount": 60000, "method": "transferencia"}	\N
638	2026-12-18 22:05:44.572798-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b8d72463-c0a6-4c71-a27b-1218a2336174	cobrar	\N	{"amount": 9000, "method": "transferencia"}	\N
639	2026-12-18 22:12:13.394244-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1494273c-e721-4b77-94de-bf96739572bd	crear	\N	{"total": 18000, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
640	2026-12-18 22:12:48.160469-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1494273c-e721-4b77-94de-bf96739572bd	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
641	2026-12-19 00:06:22.423366-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 58700, "salidas": 88000, "expected": 58700, "aEfectivo": 0, "aTransferencia": 0}	\N
642	2026-12-19 00:35:28.366788-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	cf086bf7-4067-4f84-8cfa-164abba312a3	abrir	\N	{"businessDay": "2026-12-19", "openingCash": 0}	\N
643	2026-12-19 00:35:42.971248-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	9a6b1f89-10da-4d38-ad5a-5fd844646cd1	crear	\N	{"total": 9000, "number": 1, "payStatus": "pagado", "skipKitchen": false}	\N
644	2026-12-19 00:35:45.290942-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	9a6b1f89-10da-4d38-ad5a-5fd844646cd1	saltear-cocina	{"number": 1, "status": "nuevo"}	{"status": "listo"}	\N
645	2026-12-19 00:36:00.303952-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	cf086bf7-4067-4f84-8cfa-164abba312a3	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 9000, "salidas": 0, "expected": 9000, "aEfectivo": 0, "aTransferencia": 0}	\N
646	2026-12-19 20:07:13.944592-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	f06309fb-cb7b-4f12-aac3-ed8f231922fa	abrir	\N	{"businessDay": "2026-12-19", "openingCash": 18100}	\N
647	2026-12-19 20:11:25.980348-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	fc1ca9da-879c-4e24-bcaf-6beeaa353d52	crear	\N	{"cost": null, "name": "Empanada de Pollo", "price": 1000, "stock": null, "active": true, "recipe": [["82d6c32c-5066-4bb5-b27b-9460f4cd7485", 20]], "kitchen": true, "prepMin": 10, "categoryId": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "components": []}	\N
648	2026-12-19 20:14:01.446352-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	fc1ca9da-879c-4e24-bcaf-6beeaa353d52	editar	{"id": "fc1ca9da-879c-4e24-bcaf-6beeaa353d52", "cost": null, "name": "Empanada de Pollo", "price": 1000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "cost": null, "name": "Empanada de Pollo", "price": 1000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
649	2026-12-19 20:18:39.0881-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	editar	{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "cost": null, "name": "Lomo Pollo", "price": 12000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "name": "Lomo Pollo", "price": 14000, "prepMin": 10}	\N
650	2026-12-19 20:18:48.582381-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	editar	{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "cost": null, "name": "Lomo Pollo", "price": 14000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "cost": null, "name": "Lomo completo Pollo", "price": 14000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": []}	\N
651	2026-12-19 20:18:58.151566-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	editar	{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "cost": null, "name": "Lomo completo Pollo", "price": 14000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "name": "Lomo completo Pollo", "price": 12000, "prepMin": 10}	\N
652	2026-12-19 21:22:23.533528-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	crear	\N	{"total": 27996, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
653	2026-12-19 21:25:08.360795-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	fd2e45e1-8c1c-4c4b-a7c5-bae28f034acc	crear	\N	{"total": 10000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
654	2026-12-19 21:32:31.365265-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	cobrar	\N	{"amount": 27996, "method": "transferencia"}	\N
655	2026-12-19 21:32:36.49576-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	fd2e45e1-8c1c-4c4b-a7c5-bae28f034acc	cobrar	\N	{"amount": 10000, "method": "transferencia"}	\N
656	2026-12-19 21:32:48.166376-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	44169c15-1246-4da5-aeb9-2d02d999ca8a	crear	\N	{"total": 12000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
657	2026-12-19 21:58:30.059354-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	44169c15-1246-4da5-aeb9-2d02d999ca8a	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
658	2026-12-19 23:00:38.343427-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	06f5b063-5e60-4752-b75a-b487c3a2f48a	crear	\N	{"total": 9000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
659	2026-12-19 23:21:34.179607-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	06f5b063-5e60-4752-b75a-b487c3a2f48a	cobrar	\N	{"amount": 9000, "method": "transferencia"}	\N
660	2026-12-20 00:31:27.909103-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	27f81893-fd5f-4887-a28d-755ab79af0ae	crear	\N	{"total": 4000, "number": 6, "payStatus": "pagado", "skipKitchen": false}	\N
661	2026-12-20 00:34:51.81678-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	f06309fb-cb7b-4f12-aac3-ed8f231922fa	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 34100, "salidas": 0, "expected": 34100, "aEfectivo": 0, "aTransferencia": 0}	\N
694	2026-12-20 19:57:15.668582-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	d4af1832-2bd9-4333-9283-33182c309b11	abrir	\N	{"businessDay": "2026-12-20", "openingCash": 30100}	\N
695	2026-12-20 22:36:00.966342-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f155fc88-e153-44ce-8a0d-1f9e192a8137	crear	\N	{"total": 27996, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
696	2026-12-20 22:42:24.554271-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	0a97f7c8-016c-4e82-8ca6-410bf0e171a4	crear	\N	{"total": 18000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
697	2026-12-20 23:02:40.045779-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f155fc88-e153-44ce-8a0d-1f9e192a8137	cobrar	\N	{"amount": 27996, "method": "efectivo"}	\N
698	2026-12-20 23:02:44.931083-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	0a97f7c8-016c-4e82-8ca6-410bf0e171a4	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
699	2026-12-20 23:11:02.844548-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ad692239-4691-43bd-973a-ec236fcb75e0	crear	\N	{"total": 12000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
700	2026-12-20 23:34:34.565396-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ad692239-4691-43bd-973a-ec236fcb75e0	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
701	2026-12-20 23:50:02.64036-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a785b7bd-7b15-41ec-afc0-7e024318734f	crear	\N	{"total": 4000, "number": 4, "payStatus": "pagado", "skipKitchen": false}	\N
702	2026-12-21 00:23:40.518845-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	792f3d7a-db7d-48d9-be62-54f5a4950a7a	crear	\N	{"total": 10000, "number": 5, "payStatus": "pagado", "skipKitchen": false}	\N
703	2026-12-21 00:32:28.067079-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	5b617b83-a026-4355-9e12-9d7adaa81c98	crear	\N	{"total": 15000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
704	2026-12-21 00:41:59.723386-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c8e6283c-11c6-41c7-be5e-076e8576b53e	crear	\N	{"total": 6000, "number": 7, "payStatus": "pagado", "skipKitchen": false}	\N
705	2026-12-21 00:42:23.909697-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	792f3d7a-db7d-48d9-be62-54f5a4950a7a	saltear-cocina	{"number": 5, "status": "nuevo"}	{"status": "listo"}	\N
706	2026-12-21 00:52:02.031697-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	5b617b83-a026-4355-9e12-9d7adaa81c98	cobrar	\N	{"amount": 15000, "method": "efectivo"}	\N
707	2026-12-21 00:52:07.437314-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	5b617b83-a026-4355-9e12-9d7adaa81c98	saltear-cocina	{"number": 6, "status": "nuevo"}	{"status": "listo"}	\N
708	2026-12-21 00:55:20.390377-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c8e6283c-11c6-41c7-be5e-076e8576b53e	saltear-cocina	{"number": 7, "status": "nuevo"}	{"status": "listo"}	\N
709	2026-12-21 00:57:12.534955-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	d4af1832-2bd9-4333-9283-33182c309b11	cerrar	\N	{"diff": 4, "status": "tolerancia", "counted": 99100, "salidas": 0, "expected": 99096, "aEfectivo": 0, "aTransferencia": 0}	\N
742	2026-12-21 18:06:51.950455-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	48f4e776-2bdb-418a-b32f-fce7c25e585e	abrir	\N	{"businessDay": "2026-12-21", "openingCash": 0}	\N
743	2026-12-21 18:07:50.320705-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	6097f2cf-7196-4dd5-9613-e62f57634400	crear	\N	{"total": 10000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
744	2026-12-21 18:08:05.852594-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	6097f2cf-7196-4dd5-9613-e62f57634400	cobrar	\N	{"amount": 10000, "method": "efectivo"}	\N
745	2026-12-21 18:08:07.608267-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	order	6097f2cf-7196-4dd5-9613-e62f57634400	cancelar	{"total": 10000, "number": 1, "status": "nuevo", "payStatus": "pagado"}	{"status": "cancelado", "refunded": 10000, "stockReturned": true}	test
746	2026-12-21 18:10:51.925201-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	shift	48f4e776-2bdb-418a-b32f-fce7c25e585e	cerrar	\N	{"diff": 0, "status": "none", "counted": 0, "salidas": 0, "expected": 0, "aEfectivo": 0, "aTransferencia": 0}	\N
747	2026-12-22 19:42:00.728229-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	aef1942e-dc47-437d-84bf-bed06e2ea6bd	abrir	\N	{"businessDay": "2026-12-22", "openingCash": 108100}	\N
748	2026-12-22 21:42:11.492696-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	8923d49d-918a-4b79-8cec-0a33926dda9f	salida	\N	{"amount": 22000, "source": "efectivo"}	limpieza
749	2026-12-22 21:51:37.022049-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cda51249-dad6-46c9-80e2-3452f374d4ab	crear	\N	{"total": 15000, "number": 1, "payStatus": "pagado", "skipKitchen": false}	\N
750	2026-12-22 21:51:39.834192-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cda51249-dad6-46c9-80e2-3452f374d4ab	saltear-cocina	{"number": 1, "status": "nuevo"}	{"status": "listo"}	\N
751	2026-12-22 21:51:54.757547-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	62e810b2-36b7-4e44-a0bc-987c90df16b9	crear	\N	{"total": 10000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
752	2026-12-22 22:12:37.310916-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	crear	\N	{"total": 27000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
753	2026-12-22 22:18:42.896179-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	62e810b2-36b7-4e44-a0bc-987c90df16b9	cobrar	\N	{"amount": 10000, "method": "transferencia"}	\N
754	2026-12-22 22:39:49.132909-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	crear	\N	{"total": 31996, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
755	2026-12-22 22:41:52.163697-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	df2a9d64-a4a4-4e3d-928e-05954d05a44c	crear	\N	{"total": 15000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
756	2026-12-22 22:57:10.018446-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	cobrar	\N	{"amount": 27000, "method": "efectivo"}	\N
757	2026-12-22 23:17:07.333354-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	cobrar	\N	{"amount": 31996, "method": "efectivo"}	\N
758	2026-12-22 23:18:01.572734-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	crear	\N	{"total": 14500, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
759	2026-12-22 23:18:56.291179-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	df2a9d64-a4a4-4e3d-928e-05954d05a44c	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
760	2026-12-22 23:19:00.410237-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	cobrar	\N	{"amount": 14500, "method": "transferencia"}	\N
761	2026-12-22 23:35:41.044655-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	saltear-cocina	{"number": 6, "status": "preparando"}	{"status": "listo"}	\N
762	2026-12-23 00:14:05.075819-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	aef1942e-dc47-437d-84bf-bed06e2ea6bd	cerrar	\N	{"diff": 4, "status": "tolerancia", "counted": 145100, "salidas": 22000, "expected": 145096, "aEfectivo": 0, "aTransferencia": 0}	\N
763	2026-12-23 20:06:21.878706-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	70c1f44f-0e52-4a69-9972-d914a15f28d2	abrir	\N	{"businessDay": "2026-12-23", "openingCash": 145100}	\N
764	2026-12-23 20:26:44.341784-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	19f65ea0-e75a-4f35-ac1b-20a6a45c4b17	salida	\N	{"amount": 6700, "source": "efectivo"}	tomate y aceite
765	2026-12-23 21:28:30.504598-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	10bbab21-4407-4d1e-91cd-b0336c59963d	salida	\N	{"amount": 2700, "source": "efectivo"}	condimento y salsa
766	2026-12-23 21:34:24.64054-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7a1b5766-f8c0-4ab0-90fd-3960e7c8df06	crear	\N	{"total": 15000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
767	2026-12-23 22:59:50.437423-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7a1b5766-f8c0-4ab0-90fd-3960e7c8df06	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
768	2026-12-23 22:59:55.650433-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	83b8c717-a654-41f6-b78e-ccbf58cb72df	crear	\N	{"total": 12000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
769	2026-12-23 23:06:07.599318-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c2417df9-4981-44d6-8c8c-855e7a1ccfeb	crear	\N	{"total": 12000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
770	2026-12-23 23:15:07.004582-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a9ac46b3-42cc-44d8-896c-2e35c53cd89c	crear	\N	{"total": 12000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
771	2026-12-23 23:30:34.946435-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	83b8c717-a654-41f6-b78e-ccbf58cb72df	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
772	2026-12-23 23:30:39.490081-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c2417df9-4981-44d6-8c8c-855e7a1ccfeb	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
773	2026-12-23 23:31:40.587304-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "cost": null, "name": "Empanada Carne", "price": 1000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Carne", "price": 1500, "prepMin": 10}	\N
774	2026-12-23 23:32:29.948523-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0543f0cf-f665-44b1-8830-dc8760ed982d	crear	\N	{"cost": null, "name": "docena jamon y queso", "price": 14000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "components": [["a55c1d5a-b00e-42fd-8789-2c7f1846db5e", 12]]}	\N
775	2026-12-23 23:32:37.195506-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	editar	{"id": "a55c1d5a-b00e-42fd-8789-2c7f1846db5e", "cost": null, "name": "Empanada Jamon y Queso", "price": 1166, "stock": null, "active": true, "kitchen": true, "prep_min": 3, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Jamon y Queso", "price": 1500, "prepMin": 3}	\N
776	2026-12-23 23:32:46.610373-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "cost": null, "name": "Empanada Carne", "price": 1500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Carne", "price": 1200, "prepMin": 10}	\N
777	2026-12-23 23:33:13.945362-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	f84e1177-8dc1-4fd4-a3d2-c9089c4fe1c3	crear	\N	{"cost": null, "name": "docena carne", "price": 12000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "components": [["7d61921c-9b79-4e80-b200-e1952c6d0a7f", 12]]}	\N
778	2026-12-23 23:33:51.894038-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c71f5917-4a9a-47b6-911d-0e3ab0768dbc	crear	\N	{"total": 8000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
779	2026-12-23 23:37:14.138961-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	fc1ca9da-879c-4e24-bcaf-6beeaa353d52	editar	{"id": "fc1ca9da-879c-4e24-bcaf-6beeaa353d52", "cost": null, "name": "Empanada de Pollo", "price": 1000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada de Pollo", "price": 1200, "prepMin": 10}	\N
780	2026-12-23 23:37:43.604452-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	1906d2a4-30ec-453a-b296-2c70a32f6a5f	crear	\N	{"cost": null, "name": "docena de pollo", "price": 12000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "components": [["fc1ca9da-879c-4e24-bcaf-6beeaa353d52", 12]]}	\N
781	2026-12-23 23:58:11.697652-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a9ac46b3-42cc-44d8-896c-2e35c53cd89c	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
782	2026-12-23 23:58:15.337684-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c71f5917-4a9a-47b6-911d-0e3ab0768dbc	cobrar	\N	{"amount": 8000, "method": "efectivo"}	\N
783	2026-12-24 00:00:35.300378-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	70c1f44f-0e52-4a69-9972-d914a15f28d2	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 179700, "salidas": 9400, "expected": 179700, "aEfectivo": 0, "aTransferencia": 0}	\N
816	2026-12-25 20:12:25.551458-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	fc80103b-0d06-41b5-a645-e54cda633b0d	abrir	\N	{"businessDay": "2026-12-25", "openingCash": 181200}	\N
817	2026-12-25 20:15:45.617737-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	aaff855f-2af3-4b05-a816-ed80f26e845d	crear	\N	{"total": 5000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
818	2026-12-25 20:18:16.951647-03	3e48deac-9672-4089-8718-47eedb8b61fb	cash_move	651d179f-26ff-4077-a438-716b20c8a3de	salida	\N	{"amount": 9000, "source": "efectivo"}	tomate
819	2026-12-25 20:18:25.194419-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	eacf5fb1-0445-4613-9185-2313f088a6b1	crear	\N	{"total": 4000, "number": 2, "payStatus": "pagado", "skipKitchen": false}	\N
820	2026-12-25 20:30:33.403309-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	aaff855f-2af3-4b05-a816-ed80f26e845d	cobrar	\N	{"amount": 5000, "method": "efectivo"}	\N
821	2026-12-25 21:29:11.950345-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8bc33ab7-81fa-4aa5-8e4e-038974cdddb9	crear	\N	{"total": 15000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
822	2026-12-25 21:37:34.976474-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	37639975-4bc8-408b-8e7e-aa69de855731	crear	\N	{"total": 14000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
823	2026-12-25 21:56:07.048362-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8bc33ab7-81fa-4aa5-8e4e-038974cdddb9	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
824	2026-12-25 22:15:03.837836-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	853d97ac-c94a-4a73-81ef-d82bd146a48d	crear	\N	{"total": 5000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
825	2026-12-25 22:21:17.918007-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	853d97ac-c94a-4a73-81ef-d82bd146a48d	cobrar	\N	{"amount": 5000, "method": "transferencia"}	\N
826	2026-12-25 22:21:23.840853-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	37639975-4bc8-408b-8e7e-aa69de855731	cobrar	\N	{"amount": 14000, "method": "efectivo"}	\N
827	2026-12-25 22:35:10.10499-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	crear	\N	{"total": 21000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
828	2026-12-25 23:00:58.959244-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8ee424ec-ee8d-404d-854a-cc528a2226b0	crear	\N	{"total": 30000, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
830	2026-12-25 23:01:14.265693-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	cobrar	\N	{"amount": 21000, "method": "transferencia"}	\N
831	2026-12-25 23:04:21.654629-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7c4baaeb-b233-4b9a-a261-24478ee4d263	crear	\N	{"total": 15000, "number": 8, "payStatus": "pendiente", "skipKitchen": false}	\N
832	2026-12-25 23:06:27.660827-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	crear	\N	{"total": 32000, "number": 9, "payStatus": "pendiente", "skipKitchen": false}	\N
833	2026-12-25 23:11:27.198377-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	cobrar	\N	{"amount": 32000, "method": "transferencia"}	\N
834	2026-12-25 23:36:01.390353-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7c4baaeb-b233-4b9a-a261-24478ee4d263	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
835	2026-12-25 23:49:44.977875-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7c58fc19-3f86-47e0-a67f-b37ab086c92e	crear	\N	{"total": 22000, "number": 10, "payStatus": "pendiente", "skipKitchen": false}	\N
836	2026-12-25 23:52:47.508663-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	7c58fc19-3f86-47e0-a67f-b37ab086c92e	cobrar	\N	{"amount": 22000, "method": "transferencia"}	\N
837	2026-12-26 00:22:13.420233-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	167e46fb-77ce-49e1-b1c2-6722dac52b93	crear	\N	{"total": 5000, "number": 11, "payStatus": "pendiente", "skipKitchen": false}	\N
838	2026-12-26 01:01:52.133394-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	167e46fb-77ce-49e1-b1c2-6722dac52b93	saltear-cocina	{"number": 11, "status": "nuevo"}	{"status": "listo"}	\N
839	2026-12-26 01:01:57.326347-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	167e46fb-77ce-49e1-b1c2-6722dac52b93	cobrar	\N	{"amount": 5000, "method": "efectivo"}	\N
840	2026-12-26 01:20:35.113688-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	fc80103b-0d06-41b5-a645-e54cda633b0d	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 200200, "salidas": 9000, "expected": 200200, "aEfectivo": 0, "aTransferencia": 0}	\N
873	2026-12-26 20:04:15.828091-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	45952646-b53c-4281-97df-de7973ff19b0	abrir	\N	{"businessDay": "2026-12-26", "openingCash": 40600}	\N
874	2026-12-26 22:19:00.918018-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4233bddc-5e66-4008-8a25-84e02b24d5e3	crear	\N	{"total": 12000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
875	2026-12-26 23:40:23.500718-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4233bddc-5e66-4008-8a25-84e02b24d5e3	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
876	2026-12-26 23:40:25.263331-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4233bddc-5e66-4008-8a25-84e02b24d5e3	saltear-cocina	{"number": 1, "status": "nuevo"}	{"status": "listo"}	\N
877	2026-12-26 23:42:22.294487-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b1288ec7-c3a9-4a52-be0a-91bd358a2c0e	crear	\N	{"total": 5000, "number": 2, "payStatus": "pagado", "skipKitchen": false}	\N
878	2026-12-26 23:42:25.434545-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b1288ec7-c3a9-4a52-be0a-91bd358a2c0e	saltear-cocina	{"number": 2, "status": "nuevo"}	{"status": "listo"}	\N
879	2026-12-27 00:17:52.137974-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d636184e-5046-4c1e-b3c9-ac973f8b29b9	crear	\N	{"total": 12000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
880	2026-12-27 00:18:54.701907-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d636184e-5046-4c1e-b3c9-ac973f8b29b9	cobrar	\N	{"split": {"amount": 6000, "method": "transferencia"}, "amount": 12000, "method": "efectivo"}	\N
881	2026-12-27 00:18:58.490875-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	d636184e-5046-4c1e-b3c9-ac973f8b29b9	saltear-cocina	{"number": 3, "status": "nuevo"}	{"status": "listo"}	\N
882	2026-12-27 00:38:36.73713-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	45952646-b53c-4281-97df-de7973ff19b0	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 51600, "salidas": 0, "expected": 51600, "aEfectivo": 0, "aTransferencia": 0}	\N
883	2026-12-27 20:00:06.613435-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	32f058bd-795a-48fa-ab68-44f7947ac48e	abrir	\N	{"businessDay": "2026-12-27", "openingCash": 54600}	\N
884	2026-12-27 21:14:02.210508-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	fc19bb61-0b56-4bae-8faa-cdbca8015cce	crear	\N	{"total": 15000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
885	2026-12-27 21:25:31.857023-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	crear	\N	{"total": 20000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
886	2026-12-27 22:05:10.501002-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	cobrar	\N	{"amount": 20000, "method": "efectivo"}	\N
887	2026-12-27 22:07:47.972812-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	fc19bb61-0b56-4bae-8faa-cdbca8015cce	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
888	2026-12-27 22:07:52.907686-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a39416d9-3bfb-47b9-9afa-c98248d98552	crear	\N	{"total": 31500, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
889	2026-12-27 22:19:56.655623-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a0f87313-d73d-4998-8e75-43cc2e2ff842	crear	\N	{"total": 22500, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
890	2026-12-27 22:21:25.555073-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	crear	\N	{"total": 9000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
891	2026-12-27 22:26:58.416034-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a39416d9-3bfb-47b9-9afa-c98248d98552	cobrar	\N	{"amount": 31500, "method": "transferencia"}	\N
892	2026-12-27 22:40:56.831433-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	cobrar	\N	{"amount": 9000, "method": "transferencia"}	\N
893	2026-12-27 22:41:23.848185-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	saltear-cocina	{"number": 5, "status": "preparando"}	{"status": "listo"}	\N
894	2026-12-27 22:43:31.252801-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a0f87313-d73d-4998-8e75-43cc2e2ff842	cobrar	\N	{"amount": 22500, "method": "transferencia"}	\N
895	2026-12-27 22:43:33.25749-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	a0f87313-d73d-4998-8e75-43cc2e2ff842	saltear-cocina	{"number": 4, "status": "preparando"}	{"status": "listo"}	\N
896	2026-12-27 22:57:46.24618-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1fa430d4-564e-464c-a9c9-13fb04f8f605	crear	\N	{"total": 15000, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
897	2026-12-27 22:59:21.401326-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1d447fed-a634-4bc1-9700-eeb9e362bced	crear	\N	{"total": 3000, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
898	2026-12-27 22:59:27.761567-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1fa430d4-564e-464c-a9c9-13fb04f8f605	cobrar	\N	{"amount": 15000, "method": "efectivo"}	\N
899	2026-12-27 22:59:47.761523-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1d447fed-a634-4bc1-9700-eeb9e362bced	cobrar	\N	{"amount": 3000, "method": "transferencia"}	\N
900	2026-12-28 00:34:17.707042-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	32f058bd-795a-48fa-ab68-44f7947ac48e	cerrar	\N	{"diff": 400, "status": "tolerancia", "counted": 90000, "salidas": 0, "expected": 89600, "aEfectivo": 0, "aTransferencia": 0}	\N
901	2026-12-29 20:01:29.621683-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	3a3d5bb3-2e79-493d-99d9-5cedfe34b104	abrir	\N	{"businessDay": "2026-12-29", "openingCash": 109600}	\N
902	2026-12-29 20:05:47.019253-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	6172e63f-b189-4004-97d3-25b4e5377961	crear	\N	{"cost": null, "name": "2 sandwich de mila", "price": 15000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "218e27c6-21f8-487d-89f5-4428eef531cd", "components": [["87f3696e-0486-491d-a100-2699af30db74", 2]]}	\N
903	2026-12-29 20:08:01.432523-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	21ffda7b-de23-4e69-ad45-daff5d44050e	editar	{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "cost": null, "name": "Lomo completo Pollo", "price": 12000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "name": "Lomo completo Pollo", "price": 10000, "prepMin": 10}	\N
904	2026-12-29 20:09:31.137334-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a47560d1-f194-413a-8594-6189e8592238	crear	\N	{"cost": null, "name": "2 Lomo de Pollo", "price": 15000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001", "components": [["21ffda7b-de23-4e69-ad45-daff5d44050e", 2]]}	\N
905	2026-12-29 20:10:04.354533-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	a47560d1-f194-413a-8594-6189e8592238	editar	{"id": "a47560d1-f194-413a-8594-6189e8592238", "cost": null, "name": "2 Lomo de Pollo", "price": 15000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "218e27c6-21f8-487d-89f5-4428eef531cd", "cost": null, "name": "2 Lomo de Pollo", "price": 15000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": [["21ffda7b-de23-4e69-ad45-daff5d44050e", 2]]}	\N
906	2026-12-29 20:54:12.849864-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ec77a92f-6a2f-415f-9e9f-3752816b6c78	crear	\N	{"total": 12000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
907	2026-12-29 21:01:19.258375-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ec77a92f-6a2f-415f-9e9f-3752816b6c78	cobrar	\N	{"amount": 12000, "method": "efectivo"}	\N
908	2026-12-29 21:44:24.879796-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4a8c1620-823a-4ab5-81cd-7f6ba45c443c	crear	\N	{"total": 14000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
909	2026-12-29 21:46:13.099008-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	2d22f628-2415-4587-813a-94c368eabd34	crear	\N	{"total": 8100, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
910	2026-12-29 21:50:00.507194-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	4a8c1620-823a-4ab5-81cd-7f6ba45c443c	cobrar	\N	{"amount": 14000, "method": "transferencia"}	\N
911	2026-12-29 22:11:09.19833-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b10f03d7-6794-425c-8d46-9a8068b26a74	crear	\N	{"total": 15000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
912	2026-12-29 22:15:16.536094-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8b68c75e-6abe-4fe7-8e6c-4350f3cb7e43	crear	\N	{"total": 4500, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
913	2026-12-29 22:30:56.884506-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b10f03d7-6794-425c-8d46-9a8068b26a74	cobrar	\N	{"amount": 15000, "method": "efectivo"}	\N
914	2026-12-29 22:32:28.215484-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	2d22f628-2415-4587-813a-94c368eabd34	cobrar	\N	{"amount": 8100, "method": "efectivo"}	\N
915	2026-12-29 22:32:34.685603-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8b68c75e-6abe-4fe7-8e6c-4350f3cb7e43	cobrar	\N	{"amount": 4500, "method": "efectivo"}	\N
916	2026-12-29 23:04:55.313603-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ee93ff63-602c-4b31-b6d2-d3ee5f2e90d7	crear	\N	{"total": 7500, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
917	2026-12-29 23:24:07.222429-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ee93ff63-602c-4b31-b6d2-d3ee5f2e90d7	cobrar	\N	{"amount": 7500, "method": "efectivo"}	\N
918	2026-12-30 00:13:34.720446-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	3a3d5bb3-2e79-493d-99d9-5cedfe34b104	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 156700, "salidas": 0, "expected": 156700, "aEfectivo": 0, "aTransferencia": 0}	\N
919	2026-12-30 19:49:56.711375-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	ba07d015-6ef9-4206-9236-2d0fb834742b	abrir	\N	{"businessDay": "2026-12-30", "openingCash": 62200}	\N
920	2026-12-30 21:58:28.516141-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	485da9a6-9716-4746-a0f5-f576e557bfd4	crear	\N	{"total": 15000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
921	2026-12-30 22:15:33.210534-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e58195d6-2ad2-491b-8655-5987ffe25547	crear	\N	{"total": 12000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
922	2026-12-30 22:25:21.885371-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ceb68af2-bddc-4ed0-b4a1-d766224c2a41	crear	\N	{"total": 14500, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
923	2026-12-30 22:26:27.716735-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	485da9a6-9716-4746-a0f5-f576e557bfd4	cobrar	\N	{"amount": 15000, "method": "efectivo"}	\N
924	2026-12-30 22:28:34.099882-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	76037859-fd7c-47ab-8ed7-8e01fd7ea015	crear	\N	{"total": 9000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
925	2026-12-30 22:35:26.071496-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	76037859-fd7c-47ab-8ed7-8e01fd7ea015	cobrar	\N	{"amount": 9000, "method": "transferencia"}	\N
926	2026-12-30 22:35:34.892512-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ceb68af2-bddc-4ed0-b4a1-d766224c2a41	cobrar	\N	{"amount": 14500, "method": "efectivo"}	\N
927	2026-12-30 22:47:00.411986-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	e58195d6-2ad2-491b-8655-5987ffe25547	cobrar	\N	{"amount": 12000, "method": "transferencia"}	\N
928	2026-12-30 22:47:37.960919-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c0dfafa1-4434-45f2-b54b-78cb82324d01	crear	\N	{"total": 10000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
929	2026-12-30 23:10:16.107724-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c0dfafa1-4434-45f2-b54b-78cb82324d01	cobrar	\N	{"amount": 10000, "method": "efectivo"}	\N
930	2026-12-30 23:59:46.659489-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	ba07d015-6ef9-4206-9236-2d0fb834742b	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 101700, "salidas": 0, "expected": 101700, "aEfectivo": 0, "aTransferencia": 0}	\N
931	2027-01-01 19:53:40.548259-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	abrir	\N	{"businessDay": "2027-01-01", "openingCash": 41500}	\N
932	2027-01-01 20:01:12.157186-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "cost": null, "name": "Empanada Carne", "price": 1200, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Carne", "price": 1300, "prepMin": 10}	\N
933	2027-01-01 20:01:37.31347-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	7d61921c-9b79-4e80-b200-e1952c6d0a7f	editar	{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "cost": null, "name": "Empanada Carne", "price": 1300, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada Carne", "price": 1250, "prepMin": 10}	\N
934	2027-01-01 20:01:48.091752-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	fc1ca9da-879c-4e24-bcaf-6beeaa353d52	editar	{"id": "fc1ca9da-879c-4e24-bcaf-6beeaa353d52", "cost": null, "name": "Empanada de Pollo", "price": 1200, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "Empanada de Pollo", "price": 1250, "prepMin": 10}	\N
935	2027-01-01 20:01:59.873814-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	editar	{"id": "8bf1b8bb-59e7-4c96-a18d-fb2307594c9e", "cost": null, "name": "Lomo Completo carne", "price": 15000, "stock": null, "active": true, "kitchen": true, "prep_min": 20, "category_id": "07a10911-d1e8-4490-8da7-736ac1d5385a"}	{"cat": "07a10911-d1e8-4490-8da7-736ac1d5385a", "name": "Lomo Completo carne", "price": 18000, "prepMin": 20}	\N
936	2027-01-01 20:02:09.836172-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0dd915ee-731a-4501-864c-84e94e349a3f	editar	{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "cost": null, "name": "Pizza Muzza", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 15, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Muzza", "price": 12000, "prepMin": 15}	\N
937	2027-01-01 20:02:16.821742-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	c7a2d38d-6501-41e6-a1ed-23da96964462	editar	{"id": "c7a2d38d-6501-41e6-a1ed-23da96964462", "cost": null, "name": "Pizza Calabresa", "price": 12000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Calabresa", "price": 14000, "prepMin": 10}	\N
938	2027-01-01 20:02:22.91504-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	caabb037-f997-42b0-806d-1a1164fb1c32	editar	{"id": "caabb037-f997-42b0-806d-1a1164fb1c32", "cost": null, "name": "Pizza Fugazeta", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Fugazeta", "price": 13000, "prepMin": 10}	\N
939	2027-01-01 20:02:29.985976-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0543f0cf-f665-44b1-8830-dc8760ed982d	editar	{"id": "0543f0cf-f665-44b1-8830-dc8760ed982d", "cost": null, "name": "docena jamon y queso", "price": 14000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "docena jamon y queso", "price": 16000, "prepMin": 10}	\N
940	2027-01-01 20:02:37.561443-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	c415e7c5-f88c-4134-a009-1572b475597a	editar	{"id": "c415e7c5-f88c-4134-a009-1572b475597a", "cost": null, "name": "Pizza Especial", "price": 14000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Especial", "price": 16000, "prepMin": 10}	\N
941	2027-01-01 20:02:46.817636-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	f84e1177-8dc1-4fd4-a3d2-c9089c4fe1c3	editar	{"id": "f84e1177-8dc1-4fd4-a3d2-c9089c4fe1c3", "cost": null, "name": "docena carne", "price": 12000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "docena carne", "price": 14000, "prepMin": 10}	\N
942	2027-01-01 20:02:55.93115-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	b351b284-9874-47a9-8805-451b10dc74bb	editar	{"id": "b351b284-9874-47a9-8805-451b10dc74bb", "cost": null, "name": "Pizza Napolitana", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Pizza Napolitana", "price": 13000, "prepMin": 10}	\N
943	2027-01-01 20:03:02.83007-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	1906d2a4-30ec-453a-b296-2c70a32f6a5f	editar	{"id": "1906d2a4-30ec-453a-b296-2c70a32f6a5f", "cost": null, "name": "docena de pollo", "price": 12000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b"}	{"cat": "e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b", "name": "docena de pollo", "price": 14000, "prepMin": 10}	\N
944	2027-01-01 20:03:06.543836-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	43917f96-b967-4c4f-9678-1958394f3757	editar	{"id": "43917f96-b967-4c4f-9678-1958394f3757", "cost": null, "name": "Burger Comun", "price": 4500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger Comun", "price": 5000, "prepMin": 10}	\N
945	2027-01-01 20:03:11.879587-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ffe57230-f715-48a8-8ba9-e60892ca79e8	editar	{"id": "ffe57230-f715-48a8-8ba9-e60892ca79e8", "cost": null, "name": "Burger cheddar comun", "price": 5000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger cheddar comun", "price": 6000, "prepMin": 10}	\N
946	2027-01-01 20:03:19.86565-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	df33e36a-51ce-4188-84a1-b78c448958b8	editar	{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "cost": null, "name": "Burger  Completa", "price": 7500, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger  Completa", "price": 8500, "prepMin": 10}	\N
947	2027-01-01 20:03:26.885041-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	editar	{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "cost": null, "name": "Burger Doble Bacon Cheddar", "price": 9000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "11111111-1111-4111-8111-000000000001", "name": "Burger Doble Bacon Cheddar", "price": 10000, "prepMin": 10}	\N
948	2027-01-01 20:04:04.052064-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	editar	{"id": "b3545d8f-f3f4-4bfa-839a-f1205f17ddac", "cost": null, "name": "Promo 2 muzza", "price": 15000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "218e27c6-21f8-487d-89f5-4428eef531cd"}	{"cat": "218e27c6-21f8-487d-89f5-4428eef531cd", "name": "Promo 2 muzza", "price": 18000, "prepMin": 10}	\N
949	2027-01-01 20:04:15.193813-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	f785d326-8e0b-4b3d-b959-0cf9f54a74df	editar	{"id": "f785d326-8e0b-4b3d-b959-0cf9f54a74df", "cost": null, "name": "Promo 2 completas", "price": 12000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "218e27c6-21f8-487d-89f5-4428eef531cd"}	{"cat": "218e27c6-21f8-487d-89f5-4428eef531cd", "name": "Promo 2 completas", "price": 15000, "prepMin": 10}	\N
950	2027-01-01 20:04:56.871912-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	63b22202-bab9-4fd3-b49d-fd6c77dba6ba	crear	\N	{"cost": null, "name": "2 comun cheddar", "price": 10000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "11111111-1111-4111-8111-000000000001", "components": [["ffe57230-f715-48a8-8ba9-e60892ca79e8", 2]]}	\N
951	2027-01-01 20:05:17.362707-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	63b22202-bab9-4fd3-b49d-fd6c77dba6ba	editar	{"id": "63b22202-bab9-4fd3-b49d-fd6c77dba6ba", "cost": null, "name": "2 comun cheddar", "price": 10000, "stock": null, "active": true, "kitchen": true, "prep_min": 10, "category_id": "11111111-1111-4111-8111-000000000001"}	{"cat": "218e27c6-21f8-487d-89f5-4428eef531cd", "cost": null, "name": "Promo 2 comun cheddar", "price": 10000, "stock": null, "active": true, "kitchen": true, "prepMin": 10, "components": [["ffe57230-f715-48a8-8ba9-e60892ca79e8", 2]]}	\N
952	2027-01-01 20:08:19.619652-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	b9b2f104-706e-4669-a7fb-2358775e4906	crear	\N	{"cost": null, "name": "Promo 2 doble cheddar", "price": 18000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "218e27c6-21f8-487d-89f5-4428eef531cd", "components": [["ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", 2]]}	\N
953	2027-01-01 20:09:18.72676-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	17b7a9c1-36c2-4d7d-9a26-b24778a41730	crear	\N	{"cost": null, "name": "Promo 1 muzza + 1 Especial", "price": 25000, "stock": null, "active": true, "recipe": [], "kitchen": true, "prepMin": 10, "categoryId": "218e27c6-21f8-487d-89f5-4428eef531cd", "components": [["0dd915ee-731a-4501-864c-84e94e349a3f", 1], ["c415e7c5-f88c-4134-a009-1572b475597a", 1]]}	\N
954	2027-01-01 21:12:06.820609-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	407a91bd-2029-4373-ae60-e074b73d19b3	crear	\N	{"total": 10000, "number": 1, "payStatus": "pendiente", "skipKitchen": false}	\N
955	2027-01-01 21:13:57.253849-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8a55af92-834d-4a75-afa2-f643690b7670	crear	\N	{"total": 18000, "number": 2, "payStatus": "pendiente", "skipKitchen": false}	\N
956	2027-01-01 21:35:45.396131-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8a55af92-834d-4a75-afa2-f643690b7670	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
957	2027-01-01 21:37:19.331262-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	407a91bd-2029-4373-ae60-e074b73d19b3	cobrar	\N	{"amount": 10000, "method": "efectivo"}	\N
958	2027-01-01 21:46:30.792338-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	crear	\N	{"total": 18000, "number": 3, "payStatus": "pendiente", "skipKitchen": false}	\N
959	2027-01-01 21:47:29.301115-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ae390769-86d3-4529-9bf4-acee2f6d7703	crear	\N	{"total": 10000, "number": 4, "payStatus": "pendiente", "skipKitchen": false}	\N
960	2027-01-01 21:47:57.801866-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ae390769-86d3-4529-9bf4-acee2f6d7703	cancelar	{"total": 10000, "number": 4, "status": "nuevo", "payStatus": "pendiente"}	{"status": "cancelado", "refunded": 0, "stockReturned": true}	Cargado por error
961	2027-01-01 21:53:54.783648-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
962	2027-01-01 22:28:54.054118-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ba14054f-f94a-48a1-9ddd-79735c84cd9c	crear	\N	{"total": 18000, "number": 5, "payStatus": "pendiente", "skipKitchen": false}	\N
963	2027-01-01 22:30:20.638562-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ba14054f-f94a-48a1-9ddd-79735c84cd9c	cobrar	\N	{"amount": 18000, "method": "transferencia"}	\N
964	2027-01-01 22:39:18.349717-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	32df829c-fe5b-4d5b-8ce2-a4d528a828e2	crear	\N	{"total": 20500, "number": 6, "payStatus": "pendiente", "skipKitchen": false}	\N
965	2027-01-01 22:41:49.597054-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	32df829c-fe5b-4d5b-8ce2-a4d528a828e2	cobrar	\N	{"amount": 20500, "method": "transferencia"}	\N
966	2027-01-01 22:44:03.316143-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b9235a99-026b-4071-8528-4ef16ed3ec99	crear	\N	{"total": 24000, "number": 7, "payStatus": "pendiente", "skipKitchen": false}	\N
967	2027-01-01 22:44:35.213463-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	9bcde44d-916d-4e91-9174-eb92706ffc39	crear	\N	{"total": 15000, "number": 8, "payStatus": "pendiente", "skipKitchen": false}	\N
968	2027-01-01 22:48:21.426633-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	crear	\N	{"total": 14000, "number": 9, "payStatus": "pendiente", "skipKitchen": false}	\N
969	2027-01-01 22:50:16.586903-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	9bcde44d-916d-4e91-9174-eb92706ffc39	cancelar	{"total": 15000, "number": 8, "status": "preparando", "payStatus": "pendiente"}	{"status": "cancelado", "refunded": 0, "stockReturned": false}	Cargado por error
970	2027-01-01 22:50:25.36488-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1a2611af-29cd-4481-83b5-b20562e3821a	crear	\N	{"total": 15000, "number": 10, "payStatus": "pendiente", "skipKitchen": false}	\N
971	2027-01-01 23:01:30.543666-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	b9235a99-026b-4071-8528-4ef16ed3ec99	cobrar	\N	{"amount": 24000, "method": "transferencia"}	\N
972	2027-01-01 23:15:01.95027-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	1a2611af-29cd-4481-83b5-b20562e3821a	cobrar	\N	{"amount": 15000, "method": "transferencia"}	\N
973	2027-01-01 23:21:27.446959-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	22ce989b-aeb7-4609-834d-533cae1d5a4d	crear	\N	{"total": 10000, "number": 11, "payStatus": "pendiente", "skipKitchen": false}	\N
974	2027-01-01 23:24:27.158133-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	cobrar	\N	{"amount": 14000, "method": "transferencia"}	\N
975	2027-01-01 23:24:39.650188-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	22ce989b-aeb7-4609-834d-533cae1d5a4d	cobrar	\N	{"amount": 10000, "method": "transferencia"}	\N
976	2027-01-01 23:30:36.666357-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	39a360f3-0077-4dde-a09f-a55e34025c14	crear	\N	{"total": 8500, "number": 12, "payStatus": "pendiente", "skipKitchen": false}	\N
977	2027-01-01 23:46:29.857992-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	39a360f3-0077-4dde-a09f-a55e34025c14	cobrar	\N	{"amount": 8500, "method": "transferencia"}	\N
\.


--
-- Data for Name: cash_counts; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.cash_counts (shift_id, denomination, qty) FROM stdin;
e81f3cac-e58c-4d35-b792-e1ab0ef7b058	20000	2
e81f3cac-e58c-4d35-b792-e1ab0ef7b058	10000	8
e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2000	8
e81f3cac-e58c-4d35-b792-e1ab0ef7b058	1000	23
e81f3cac-e58c-4d35-b792-e1ab0ef7b058	500	2
e81f3cac-e58c-4d35-b792-e1ab0ef7b058	200	7
e81f3cac-e58c-4d35-b792-e1ab0ef7b058	100	15
ec39ea1d-1e18-460c-9e3b-02929aa6e2cc	10000	1
8cae306e-979b-4278-bc79-1d282ecd67f3	10000	1
8cae306e-979b-4278-bc79-1d282ecd67f3	2000	1
8cae306e-979b-4278-bc79-1d282ecd67f3	1000	3
92a8f314-6d48-4fba-858a-3d2cee80fe37	20000	8
92a8f314-6d48-4fba-858a-3d2cee80fe37	10000	1
92a8f314-6d48-4fba-858a-3d2cee80fe37	2000	3
92a8f314-6d48-4fba-858a-3d2cee80fe37	1000	1
92a8f314-6d48-4fba-858a-3d2cee80fe37	500	1
92a8f314-6d48-4fba-858a-3d2cee80fe37	200	1
92a8f314-6d48-4fba-858a-3d2cee80fe37	100	2
418658c4-1fc0-43d8-9147-9659ce4091ac	10000	11
418658c4-1fc0-43d8-9147-9659ce4091ac	200	6
418658c4-1fc0-43d8-9147-9659ce4091ac	100	17
2a895bed-ed09-4f04-85c1-270ed19a7fc3	20000	4
2a895bed-ed09-4f04-85c1-270ed19a7fc3	10000	1
2a895bed-ed09-4f04-85c1-270ed19a7fc3	2000	1
2a895bed-ed09-4f04-85c1-270ed19a7fc3	200	3
2a895bed-ed09-4f04-85c1-270ed19a7fc3	100	1
9914558b-e169-403c-a286-d5126e8f02bd	10000	1
9914558b-e169-403c-a286-d5126e8f02bd	2000	3
9914558b-e169-403c-a286-d5126e8f02bd	1000	11
9914558b-e169-403c-a286-d5126e8f02bd	500	1
9914558b-e169-403c-a286-d5126e8f02bd	200	2
9914558b-e169-403c-a286-d5126e8f02bd	100	6
2372f475-cb01-420a-8e6e-2b00146f280a	20000	2
2372f475-cb01-420a-8e6e-2b00146f280a	2000	17
2372f475-cb01-420a-8e6e-2b00146f280a	1000	14
2372f475-cb01-420a-8e6e-2b00146f280a	500	1
2372f475-cb01-420a-8e6e-2b00146f280a	200	6
2372f475-cb01-420a-8e6e-2b00146f280a	100	10
de9c5029-bdc7-4871-9fb8-b4576968947c	20000	2
de9c5029-bdc7-4871-9fb8-b4576968947c	2000	16
de9c5029-bdc7-4871-9fb8-b4576968947c	1000	14
de9c5029-bdc7-4871-9fb8-b4576968947c	500	1
de9c5029-bdc7-4871-9fb8-b4576968947c	200	6
de9c5029-bdc7-4871-9fb8-b4576968947c	100	10
1f84021b-df48-4c76-b634-966983d14209	20000	3
1f84021b-df48-4c76-b634-966983d14209	10000	1
1f84021b-df48-4c76-b634-966983d14209	2000	18
1f84021b-df48-4c76-b634-966983d14209	1000	14
1f84021b-df48-4c76-b634-966983d14209	500	1
1f84021b-df48-4c76-b634-966983d14209	200	6
1f84021b-df48-4c76-b634-966983d14209	100	10
43a2d75c-06ac-49d5-b4c4-e89bd306c948	20000	5
43a2d75c-06ac-49d5-b4c4-e89bd306c948	10000	4
43a2d75c-06ac-49d5-b4c4-e89bd306c948	2000	1
43a2d75c-06ac-49d5-b4c4-e89bd306c948	1000	12
43a2d75c-06ac-49d5-b4c4-e89bd306c948	500	1
43a2d75c-06ac-49d5-b4c4-e89bd306c948	200	6
43a2d75c-06ac-49d5-b4c4-e89bd306c948	100	10
135ee06b-f817-493c-993f-cbaa5bcbfe4c	20000	5
135ee06b-f817-493c-993f-cbaa5bcbfe4c	10000	2
135ee06b-f817-493c-993f-cbaa5bcbfe4c	1000	11
135ee06b-f817-493c-993f-cbaa5bcbfe4c	500	1
135ee06b-f817-493c-993f-cbaa5bcbfe4c	200	6
135ee06b-f817-493c-993f-cbaa5bcbfe4c	100	10
b4f3db2a-fdc1-4083-af19-c4096c8bff83	20000	6
b4f3db2a-fdc1-4083-af19-c4096c8bff83	10000	1
b4f3db2a-fdc1-4083-af19-c4096c8bff83	2000	1
b4f3db2a-fdc1-4083-af19-c4096c8bff83	1000	1
b4f3db2a-fdc1-4083-af19-c4096c8bff83	200	1
5f7fd083-0ac2-4966-8da4-9a96319c3db2	20000	5
5f7fd083-0ac2-4966-8da4-9a96319c3db2	2000	8
5f7fd083-0ac2-4966-8da4-9a96319c3db2	1000	16
5f7fd083-0ac2-4966-8da4-9a96319c3db2	200	6
5f7fd083-0ac2-4966-8da4-9a96319c3db2	100	11
54833be7-59e6-4354-a95d-e792a109818d	20000	7
54833be7-59e6-4354-a95d-e792a109818d	2000	3
54833be7-59e6-4354-a95d-e792a109818d	1000	15
54833be7-59e6-4354-a95d-e792a109818d	200	4
54833be7-59e6-4354-a95d-e792a109818d	100	4
0eef58a6-7753-4966-a4ed-83ba969a11ce	20000	9
0eef58a6-7753-4966-a4ed-83ba969a11ce	10000	1
0eef58a6-7753-4966-a4ed-83ba969a11ce	1000	1
0eef58a6-7753-4966-a4ed-83ba969a11ce	200	1
c543d24c-fdf8-4a11-b2b4-d77da18d5425	20000	3
c543d24c-fdf8-4a11-b2b4-d77da18d5425	2000	11
c543d24c-fdf8-4a11-b2b4-d77da18d5425	1000	15
c543d24c-fdf8-4a11-b2b4-d77da18d5425	500	2
c543d24c-fdf8-4a11-b2b4-d77da18d5425	200	4
c543d24c-fdf8-4a11-b2b4-d77da18d5425	100	4
11de3ad5-3ba2-47a7-a644-4288cdc5b53f	20000	6
11de3ad5-3ba2-47a7-a644-4288cdc5b53f	10000	1
11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2000	3
11de3ad5-3ba2-47a7-a644-4288cdc5b53f	500	1
11de3ad5-3ba2-47a7-a644-4288cdc5b53f	200	1
23c5e451-4292-45e7-b8f1-9f7c20d78d20	20000	6
23c5e451-4292-45e7-b8f1-9f7c20d78d20	10000	1
23c5e451-4292-45e7-b8f1-9f7c20d78d20	1000	1
23c5e451-4292-45e7-b8f1-9f7c20d78d20	200	1
c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	20000	2
c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	10000	1
c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	2000	4
c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	500	1
c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	200	1
cf086bf7-4067-4f84-8cfa-164abba312a3	2000	4
cf086bf7-4067-4f84-8cfa-164abba312a3	1000	1
f06309fb-cb7b-4f12-aac3-ed8f231922fa	20000	1
f06309fb-cb7b-4f12-aac3-ed8f231922fa	10000	1
f06309fb-cb7b-4f12-aac3-ed8f231922fa	2000	2
f06309fb-cb7b-4f12-aac3-ed8f231922fa	100	1
d4af1832-2bd9-4333-9283-33182c309b11	20000	4
d4af1832-2bd9-4333-9283-33182c309b11	10000	1
d4af1832-2bd9-4333-9283-33182c309b11	2000	4
d4af1832-2bd9-4333-9283-33182c309b11	1000	1
d4af1832-2bd9-4333-9283-33182c309b11	100	1
aef1942e-dc47-437d-84bf-bed06e2ea6bd	20000	7
aef1942e-dc47-437d-84bf-bed06e2ea6bd	2000	2
aef1942e-dc47-437d-84bf-bed06e2ea6bd	1000	1
aef1942e-dc47-437d-84bf-bed06e2ea6bd	100	1
70c1f44f-0e52-4a69-9972-d914a15f28d2	20000	8
70c1f44f-0e52-4a69-9972-d914a15f28d2	10000	1
70c1f44f-0e52-4a69-9972-d914a15f28d2	2000	4
70c1f44f-0e52-4a69-9972-d914a15f28d2	1000	1
70c1f44f-0e52-4a69-9972-d914a15f28d2	500	1
70c1f44f-0e52-4a69-9972-d914a15f28d2	200	1
fc80103b-0d06-41b5-a645-e54cda633b0d	20000	10
fc80103b-0d06-41b5-a645-e54cda633b0d	200	1
45952646-b53c-4281-97df-de7973ff19b0	20000	2
45952646-b53c-4281-97df-de7973ff19b0	10000	1
45952646-b53c-4281-97df-de7973ff19b0	1000	1
45952646-b53c-4281-97df-de7973ff19b0	500	1
45952646-b53c-4281-97df-de7973ff19b0	100	1
32f058bd-795a-48fa-ab68-44f7947ac48e	20000	4
32f058bd-795a-48fa-ab68-44f7947ac48e	10000	1
3a3d5bb3-2e79-493d-99d9-5cedfe34b104	20000	7
3a3d5bb3-2e79-493d-99d9-5cedfe34b104	10000	1
3a3d5bb3-2e79-493d-99d9-5cedfe34b104	2000	3
3a3d5bb3-2e79-493d-99d9-5cedfe34b104	500	1
3a3d5bb3-2e79-493d-99d9-5cedfe34b104	200	1
ba07d015-6ef9-4206-9236-2d0fb834742b	20000	5
ba07d015-6ef9-4206-9236-2d0fb834742b	1000	1
ba07d015-6ef9-4206-9236-2d0fb834742b	500	1
ba07d015-6ef9-4206-9236-2d0fb834742b	200	1
\.


--
-- Data for Name: cash_moves; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.cash_moves (id, shift_id, kind, source, amount, reason, at, by_user) FROM stdin;
80482194-9b31-4cf2-8c27-2a565f0c524f	135ee06b-f817-493c-993f-cbaa5bcbfe4c	salida	efectivo	16000	Pago a Cajero grimm	2026-12-11 00:55:32.491902-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
d9416b09-d9b8-4dec-8868-036a59bcff26	b4f3db2a-fdc1-4083-af19-c4096c8bff83	salida	efectivo	22000	bolsa de papa	2026-12-11 19:58:52.409934-03	3e48deac-9672-4089-8718-47eedb8b61fb
120c2e65-12e2-4214-815e-6981c4b54bf0	5f7fd083-0ac2-4966-8da4-9a96319c3db2	salida	efectivo	7800	compra de jamon	2026-12-12 20:15:13.282627-03	3e48deac-9672-4089-8718-47eedb8b61fb
baac8f73-8969-4e03-bf8a-82af050016d8	5f7fd083-0ac2-4966-8da4-9a96319c3db2	salida	efectivo	5600	pan de burguer	2026-12-12 23:08:17.936144-03	3e48deac-9672-4089-8718-47eedb8b61fb
1357932a-e3f9-4967-8052-1b2fadd4c69b	54833be7-59e6-4354-a95d-e792a109818d	salida	efectivo	7600	aceite	2026-12-13 18:37:46.891639-03	3e48deac-9672-4089-8718-47eedb8b61fb
87f243ba-c7ec-4a58-9472-2472f95be415	0eef58a6-7753-4966-a4ed-83ba969a11ce	salida	efectivo	3000	limon y albahaca	2026-12-14 20:09:54.434623-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
9a1b5029-895a-4cb6-ac79-1e5d7fb69070	c543d24c-fdf8-4a11-b2b4-d77da18d5425	salida	efectivo	39000	la quebrada ( 2 harinas 0000)	2026-12-15 20:14:06.002652-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
84da3e88-3cc9-41e9-bca0-6398314eddc2	c543d24c-fdf8-4a11-b2b4-d77da18d5425	salida	efectivo	60558	valdez ( 500g queso barra, 500g panceta, 500g jamon, 500g cheddar, 1 pieza mozz)	2026-12-15 20:15:16.042633-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
57c46913-0ca7-40b5-89ca-4516bf45984e	c543d24c-fdf8-4a11-b2b4-d77da18d5425	salida	efectivo	34500	2,5 kg manteca	2026-12-15 20:15:40.176221-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
2c33519d-4432-4802-a161-337784273c6d	23c5e451-4292-45e7-b8f1-9f7c20d78d20	salida	efectivo	30000	gas	2026-12-17 23:34:40.380008-03	3e48deac-9672-4089-8718-47eedb8b61fb
900f2e48-68dd-4532-9e11-d6f988737c47	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	salida	efectivo	88000	papa, huevo, pan rayado, levadura	2026-12-18 20:13:36.011354-03	3e48deac-9672-4089-8718-47eedb8b61fb
8923d49d-918a-4b79-8cec-0a33926dda9f	aef1942e-dc47-437d-84bf-bed06e2ea6bd	salida	efectivo	22000	limpieza	2026-12-22 21:42:11.492696-03	3e48deac-9672-4089-8718-47eedb8b61fb
19f65ea0-e75a-4f35-ac1b-20a6a45c4b17	70c1f44f-0e52-4a69-9972-d914a15f28d2	salida	efectivo	6700	tomate y aceite	2026-12-23 20:26:44.341784-03	3e48deac-9672-4089-8718-47eedb8b61fb
10bbab21-4407-4d1e-91cd-b0336c59963d	70c1f44f-0e52-4a69-9972-d914a15f28d2	salida	efectivo	2700	condimento y salsa	2026-12-23 21:28:30.504598-03	3e48deac-9672-4089-8718-47eedb8b61fb
651d179f-26ff-4077-a438-716b20c8a3de	fc80103b-0d06-41b5-a645-e54cda633b0d	salida	efectivo	9000	tomate	2026-12-25 20:18:16.951647-03	3e48deac-9672-4089-8718-47eedb8b61fb
\.


--
-- Data for Name: categories; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.categories (id, label, icon, sort, deleted_at) FROM stdin;
11111111-1111-4111-8111-000000000001	Burgers	burger	0	\N
11111111-1111-4111-8111-000000000002	Acompañar	fries	1	\N
11111111-1111-4111-8111-000000000003	Bebidas	cup	2	\N
6155f897-3a17-4094-b861-bc1b6d4f3e97	Pizza	flame	3	\N
07a10911-d1e8-4490-8da7-736ac1d5385a	Lomito	package	4	\N
0a1e2f95-be9a-4f18-8cd1-adbd1e04e3fc	Promos	grid	5	2026-12-03 21:04:52.274615-03
e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b	Empanadas	sparkle	6	\N
218e27c6-21f8-487d-89f5-4428eef531cd	Promos	package	7	\N
8d210f7c-894b-45b8-aaaa-aa3f75ca294a	Sandwich	sparkle	8	\N
\.


--
-- Data for Name: ingredients; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.ingredients (id, name, unit, stock, min, cost, deleted_at) FROM stdin;
0309a102-05ed-42ac-9f96-54133747bd12	Pan Hamburguesa	u	40.000	20.000	200	\N
2bb4fde0-dfc8-4fa3-92b9-d232412642a7	Pan Lomo	u	12.000	5.000	300	\N
d1f888c1-c1f5-4aa6-9ef7-631f94bb93a1	Carne Lomo	u	7.000	4.000	4250	\N
b4e212cb-1bb5-4d77-8bed-f0aa40369313	Mozzarella	kg	6.000	1.000	13685	\N
ae548a63-9f92-49f3-835d-416ff63e3454	Jamon Cocido	kg	2.000	0.500	13150	\N
d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5	Queso Barra noal	kg	1.000	0.500	11475	\N
fcee71c5-342d-4e15-a40d-56fb426b73fb	Caja Hamburguesa/Lomito	kg	90.000	20.000	200	2026-12-03 20:22:59.955129-03
51bcfd37-35db-4111-b763-c990af473ed5	Caja Hamburguesa/lomito	u	100.000	20.000	200	\N
ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba	Lechuga	kg	0.400	0.100	1500	\N
13eab501-683c-4421-94b9-e620199e41e1	Sprite	u	9.000	5.000	3000	\N
a2678b12-1ce0-44dc-bd77-699559b0a6b5	Tapa Empanada	u	36.000	24.000	166	\N
287ac188-ab62-4133-8cb8-1fe5c2ba81c6	Cebolla	kg	20.000	2.000	1500	\N
a67975cd-0315-42cc-8d89-b86be3844bf7	carne hamburguesa	kg	20.000	4.000	10000	\N
97060c4b-c3da-4eb4-8b22-11df8bf0e925	Aceite	l	1.000	1.000	3000	2026-11-30 20:53:54.804057-03
d0c92ffa-ce66-458c-8adc-2857a898ae1b	Aceituna	kg	0.100	1.000	9000	2026-11-30 20:54:28.484861-03
22222222-2222-4222-8222-00000000000c	Agua (botella)	u	0.000	12.000	0	2026-11-30 20:54:35.933782-03
51bd23ab-7ec9-4230-bd62-509d87b94742	Azucar	kg	1.000	1.000	1600	2026-11-30 20:54:37.975322-03
22222222-2222-4222-8222-000000000002	Carne	kg	0.000	4.000	0	2026-11-30 20:54:39.492496-03
22222222-2222-4222-8222-000000000006	Cebolla	kg	0.000	1.000	0	2026-11-30 20:54:40.614656-03
22222222-2222-4222-8222-00000000000b	Gaseosa (lata)	u	0.000	24.000	0	2026-11-30 20:54:41.958676-03
4098113d-3605-4f1d-9102-fbd5f23a30d2	Harina 0000	kg	1.000	5.000	1200	2026-11-30 20:54:43.517222-03
22222222-2222-4222-8222-000000000008	Huevo	u	0.000	12.000	0	2026-11-30 20:54:45.26435-03
22222222-2222-4222-8222-000000000004	Lechuga	kg	0.000	1.000	0	2026-11-30 20:54:46.543776-03
afe21b1b-6484-45ba-9e05-52c27d099d6d	Levadura	kg	1.000	1.000	7000	2026-11-30 20:54:48.207787-03
fc488272-51db-48db-9c10-6db0ca0a3ef7	Morron Rojo	kg	1.000	1.000	7000	2026-11-30 20:54:49.454128-03
6e3b019f-5f5c-4135-a018-a51e505ea4d3	Muzarella	kg	4.000	4.000	12000	2026-11-30 20:54:51.103986-03
22222222-2222-4222-8222-000000000001	Pan	u	0.000	40.000	0	2026-11-30 20:54:52.60057-03
22222222-2222-4222-8222-000000000007	Panceta	kg	0.000	1.000	0	2026-11-30 20:54:54.160228-03
22222222-2222-4222-8222-00000000000a	Papa	kg	0.000	8.000	0	2026-11-30 20:54:55.624501-03
0bb48bbb-8250-4a10-9764-4ab4ec23ef5a	Prepizza	u	10.000	10.000	360	2026-11-30 20:54:57.547225-03
22222222-2222-4222-8222-000000000003	Queso	kg	0.000	1.000	0	2026-11-30 20:54:59.073339-03
5a752f0c-eb5f-492d-bdae-14ad2961441a	Sal	kg	1.000	1.000	2600	2026-11-30 20:55:00.497713-03
22222222-2222-4222-8222-000000000009	Salsa BBQ	kg	0.000	0.500	0	2026-11-30 20:55:01.73725-03
22222222-2222-4222-8222-000000000005	Tomate	kg	0.000	2.000	0	2026-11-30 20:55:03.093824-03
514f194d-e1cb-4040-bff7-626239e1bde9	jamon cocido	kg	1.000	2.000	13000	2026-11-30 20:55:04.878412-03
66d61671-bada-4fbb-a492-a82d2e39d917	salsa de tomate	l	1.000	3.000	1200	2026-11-30 20:55:07.139997-03
a1613c39-3a4a-4cde-9dbc-f224fc425172	ketchup natura	kg	3.000	0.500	6389	\N
939ac18c-28bc-4c00-9894-6985739f55ab	Mostaza natura	kg	3.000	0.500	3073	\N
9f32fcc8-f1e1-4e22-890c-a653a9acdb5d	Provenzal	kg	1.000	0.100	14329	\N
f128fbd4-4db4-4a5a-84eb-d7a3c07fbee5	Oregano	kg	1.000	0.100	11548	\N
555058e4-0934-4527-89ea-eca54bc46307	Pimenton Condimento	kg	1.000	0.100	10052	\N
d442a5bb-0225-4703-841f-55a158ddd7d1	Imperial Golden	l	64.000	10.000	3125	\N
a007403b-47c0-4fe6-980d-380386f54739	Azucar	kg	5.000	1.000	1249	\N
addf6991-d78f-4856-9e3c-403e6f8b43b0	Leche Entera	l	12.000	2.000	1549	\N
c889950e-c3a8-48e6-8b46-680e841d21e5	Manteca	kg	1.000	0.100	11000	\N
57fb9420-024f-495c-8d51-8c8a2fed74b5	Sal Gruesa	kg	12.000	2.000	789	\N
35a64e9b-02f9-4038-8f07-13f20cff2451	Aceitunas	u	240.000	50.000	151	\N
6f370984-9c7b-4d22-81d1-68f34839e25d	bandeja para papas	u	200.000	50.000	90	\N
8c9017b1-93b4-4696-b334-d2dc5ac9ede3	Dips	u	96.000	20.000	67	\N
8cc78a27-19c4-456f-a642-03aebccf6c49	Cono para papas	u	50.000	10.000	64	\N
5a6c9051-cd58-4212-977e-72e9a45df542	Calabresa	kg	0.500	0.100	13632	\N
8a2f7b63-e1a7-40c3-8a97-ba003a78f7c5	Panceta	kg	0.500	0.100	12080	\N
eb7c4cf1-14aa-4919-abe9-0fcccfd58087	Cheddar	kg	1.000	0.300	11830	\N
4b2282dd-7af3-435f-90c9-26581b9cf2e7	Caja Pizza	u	95.000	20.000	336	\N
4f422f2d-bacd-49d7-8ea7-5342aed67783	Caja Empanadas	u	100.000	20.000	200	\N
b218fefb-9de7-4091-b930-66b91eb3cfaa	Sal Fina	kg	4.000	0.500	1090	\N
189f4e09-11b2-4b66-a1e7-8e21922f04e9	Prepizza	u	14.000	10.000	202	\N
bbc3b0ae-d391-4f6f-b0b3-92f5cb5fb974	Tomate Triturado	kg	8.000	2.000	1475	\N
ccfd91fb-ca81-440d-bf5b-00c92149cdb6	Salsa para Pizza	kg	8.000	2.000	1725	\N
71c2dae3-faaa-4956-b545-9a656ce19abd	Papa	kg	20.000	4.000	1500	\N
3c142107-8b41-4e33-9b30-380e2073b9b5	Tomate	kg	10.000	1.000	4000	\N
c64db342-b7e6-456d-a071-0da2d8d19687	Morron Rojo	kg	2.000	0.050	2000	\N
b6e1a29f-a042-4426-bfe0-1535bdbc32c3	Morron Verde	kg	2.000	0.200	1500	\N
24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	Huevos	u	220.000	30.000	200	\N
74b00c93-0505-4c7a-8207-55aee5f9baf5	Papel Aluminio	u	150.000	30.000	275	\N
80212a72-af92-4cd5-92bd-09165f651f94	Papel Estampado negro rojo	u	200.000	30.000	90	\N
0653a59f-a9e1-4f38-90bb-a00c8d58d3d3	caja papa chicas	u	200.000	30.000	50	\N
b50fe91a-2532-4f2d-b32c-7dd6f44e1369	Carne	kg	4.000	2.000	7500	\N
0bc17d8a-ba4e-4228-88f1-49dcdcb85d9a	Coca Cola	l	30.000	10.000	3000	\N
bcd88db0-50dc-4212-b198-8a3485f2463b	Bajo Cero	l	35.000	10.000	2625	\N
479645fe-65f3-466a-8125-37a1c33b79fd	Milanesa de Pollo	u	38.000	0.000	1000	\N
82d6c32c-5066-4bb5-b27b-9460f4cd7485	Carne de Pollo	kg	3.000	0.000	10000	\N
b5a686e1-c9d6-4dc2-990e-9004184dce6e	Blend	u	50.000	20.000	1500	\N
7c565a88-1db3-459d-9459-78dc08c1d559	lomo de pollo de mila	u	5.000	0.000	1500	2026-12-18 20:36:26.980918-03
97907cbe-a9e2-4051-be92-a695d7b91a69	Lomo de pollo	u	5.000	0.000	1500	\N
\.


--
-- Data for Name: menu_items; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.menu_items (id, category_id, name, price, prep_min, stock, active, sort, deleted_at, kitchen, cost) FROM stdin;
ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	11111111-1111-4111-8111-000000000001	Burger Doble Bacon Cheddar	10000	10	\N	t	9	\N	t	\N
b3545d8f-f3f4-4bfa-839a-f1205f17ddac	218e27c6-21f8-487d-89f5-4428eef531cd	Promo 2 muzza	18000	10	\N	t	13	\N	t	\N
f785d326-8e0b-4b3d-b959-0cf9f54a74df	218e27c6-21f8-487d-89f5-4428eef531cd	Promo 2 completas	15000	10	\N	t	14	\N	t	\N
63b22202-bab9-4fd3-b49d-fd6c77dba6ba	218e27c6-21f8-487d-89f5-4428eef531cd	Promo 2 comun cheddar	10000	10	\N	t	11	\N	t	\N
b9b2f104-706e-4669-a7fb-2358775e4906	218e27c6-21f8-487d-89f5-4428eef531cd	Promo 2 doble cheddar	18000	10	\N	t	16	\N	t	\N
17b7a9c1-36c2-4d7d-9a26-b24778a41730	218e27c6-21f8-487d-89f5-4428eef531cd	Promo 1 muzza + 1 Especial	25000	10	\N	t	17	\N	t	\N
a55c1d5a-b00e-42fd-8789-2c7f1846db5e	e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b	Empanada Jamon y Queso	1500	3	\N	t	1	\N	t	\N
33333333-3333-4333-8333-000000000001	11111111-1111-4111-8111-000000000001	Clásica	1000	12	\N	t	0	2026-11-30 20:54:05.15763-03	t	\N
33333333-3333-4333-8333-000000000009	11111111-1111-4111-8111-000000000003	Gaseosa	1500	2	\N	t	0	2026-11-30 20:54:06.732563-03	t	\N
0a096170-b4e6-40cd-9172-39cdb5a1e8c9	6155f897-3a17-4094-b861-bc1b6d4f3e97	Mozzarella	12000	10	\N	t	0	2026-11-30 20:54:09.069385-03	t	\N
33333333-3333-4333-8333-000000000007	11111111-1111-4111-8111-000000000002	Papas Fritas	2200	8	\N	t	0	2026-11-30 20:54:10.580571-03	t	\N
33333333-3333-4333-8333-00000000000a	11111111-1111-4111-8111-000000000003	Agua	1200	2	\N	t	1	2026-11-30 20:54:12.352204-03	t	\N
33333333-3333-4333-8333-000000000008	11111111-1111-4111-8111-000000000002	Aros de Cebolla	2400	8	\N	t	1	2026-11-30 20:54:14.215768-03	t	\N
33333333-3333-4333-8333-000000000002	11111111-1111-4111-8111-000000000001	Doble Carne	6200	14	\N	t	1	2026-11-30 20:54:15.678974-03	t	\N
33333333-3333-4333-8333-000000000003	11111111-1111-4111-8111-000000000001	Bacon	5800	12	\N	t	2	2026-11-30 20:54:17.539424-03	t	\N
33333333-3333-4333-8333-000000000004	11111111-1111-4111-8111-000000000001	Vegetariana	4200	12	\N	t	3	2026-11-30 20:54:19.00018-03	t	\N
33333333-3333-4333-8333-000000000005	11111111-1111-4111-8111-000000000001	BBQ	5900	12	\N	t	4	2026-11-30 20:54:20.38403-03	t	\N
33333333-3333-4333-8333-000000000006	11111111-1111-4111-8111-000000000001	Especial de la Casa	6800	12	\N	t	5	2026-11-30 20:54:21.872399-03	t	\N
802ebc33-1123-4df5-81cd-42bfb009b28a	11111111-1111-4111-8111-000000000003	Gaseosa Coca Cola	4000	1	\N	t	4	\N	f	\N
eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d	11111111-1111-4111-8111-000000000003	Gaseosa Sprite	4000	1	\N	t	5	\N	f	\N
6172e63f-b189-4004-97d3-25b4e5377961	218e27c6-21f8-487d-89f5-4428eef531cd	2 sandwich de mila	15000	10	\N	t	15	\N	t	\N
994bdcc1-f71b-4d56-b789-8e2afc3791a7	11111111-1111-4111-8111-000000000002	Papas porcion chica	2500	10	\N	t	2	\N	t	\N
58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	11111111-1111-4111-8111-000000000002	Papa Porcion Grande	3000	10	\N	t	10	\N	t	\N
21ffda7b-de23-4e69-ad45-daff5d44050e	07a10911-d1e8-4490-8da7-736ac1d5385a	Lomo completo Pollo	10000	10	\N	t	1	\N	t	\N
6f27c336-f43b-4639-a440-5dbfa9434ea9	11111111-1111-4111-8111-000000000003	Cerveza Golden	4500	10	\N	t	2	\N	f	\N
a47560d1-f194-413a-8594-6189e8592238	218e27c6-21f8-487d-89f5-4428eef531cd	2 Lomo de Pollo	15000	10	\N	t	11	\N	t	\N
61ae9ff9-37a3-47cb-a87a-2bd8a8306f59	11111111-1111-4111-8111-000000000003	Cerveza Bajo Cero	4000	10	\N	t	3	\N	f	\N
b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e	11111111-1111-4111-8111-000000000002	Gratinada Extra	1000	3	\N	t	11	\N	t	\N
7d61921c-9b79-4e80-b200-e1952c6d0a7f	e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b	Empanada Carne	1250	10	\N	t	0	\N	t	\N
fc1ca9da-879c-4e24-bcaf-6beeaa353d52	e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b	Empanada de Pollo	1250	10	\N	t	2	\N	t	\N
a00744fa-6e51-4114-b2a5-0d426ac00d97	11111111-1111-4111-8111-000000000001	Medallon extra	1500	10	\N	t	10	\N	t	\N
fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	218e27c6-21f8-487d-89f5-4428eef531cd	Promo Doble Bacon Chedar	5000	10	\N	t	11	2026-12-05 12:21:57.225047-03	t	\N
f01c87da-4a28-4367-91eb-af5b47551826	218e27c6-21f8-487d-89f5-4428eef531cd	Promo Muzza	7000	10	\N	t	12	2026-12-05 12:22:03.991183-03	t	\N
94601575-bf18-4013-8b1b-3d284baf1dbb	218e27c6-21f8-487d-89f5-4428eef531cd	Promo 2 burgers + papas	6000	10	\N	t	0	2026-12-05 12:22:55.548952-03	t	\N
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	07a10911-d1e8-4490-8da7-736ac1d5385a	Lomo Completo carne	18000	20	\N	t	0	\N	t	\N
0dd915ee-731a-4501-864c-84e94e349a3f	6155f897-3a17-4094-b861-bc1b6d4f3e97	Pizza Muzza	12000	15	\N	t	1	\N	t	\N
c7a2d38d-6501-41e6-a1ed-23da96964462	6155f897-3a17-4094-b861-bc1b6d4f3e97	Pizza Calabresa	14000	10	\N	t	2	\N	t	\N
caabb037-f997-42b0-806d-1a1164fb1c32	6155f897-3a17-4094-b861-bc1b6d4f3e97	Pizza Fugazeta	13000	10	\N	t	3	\N	t	\N
0543f0cf-f665-44b1-8830-dc8760ed982d	e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b	docena jamon y queso	16000	10	\N	t	3	\N	t	\N
c415e7c5-f88c-4134-a009-1572b475597a	6155f897-3a17-4094-b861-bc1b6d4f3e97	Pizza Especial	16000	10	\N	t	4	\N	t	\N
f84e1177-8dc1-4fd4-a3d2-c9089c4fe1c3	e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b	docena carne	14000	10	\N	t	4	\N	t	\N
b351b284-9874-47a9-8805-451b10dc74bb	6155f897-3a17-4094-b861-bc1b6d4f3e97	Pizza Napolitana	13000	10	\N	t	5	\N	t	\N
87f3696e-0486-491d-a100-2699af30db74	8d210f7c-894b-45b8-aaaa-aa3f75ca294a	Sandwich de Mila	10000	10	\N	t	11	\N	t	\N
1906d2a4-30ec-453a-b296-2c70a32f6a5f	e5e5cbf1-17d0-4e4d-905a-b3dfffd8c62b	docena de pollo	14000	10	\N	t	5	\N	t	\N
43917f96-b967-4c4f-9678-1958394f3757	11111111-1111-4111-8111-000000000001	Burger Comun	5000	10	\N	t	6	\N	t	\N
ffe57230-f715-48a8-8ba9-e60892ca79e8	11111111-1111-4111-8111-000000000001	Burger cheddar comun	6000	10	\N	t	7	\N	t	\N
df33e36a-51ce-4188-84a1-b78c448958b8	11111111-1111-4111-8111-000000000001	Burger  Completa	8500	10	\N	t	8	\N	t	\N
\.


--
-- Data for Name: order_events; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.order_events (id, order_id, from_status, to_status, at, by_user) FROM stdin;
1	c58e3360-54f4-4611-9f7e-2fa6de72a527	\N	nuevo	2026-12-03 21:34:00.646265-03	3e48deac-9672-4089-8718-47eedb8b61fb
2	270e82f5-f207-4522-a4d2-8393e4be1e1a	\N	nuevo	2026-12-04 20:01:33.24203-03	3e48deac-9672-4089-8718-47eedb8b61fb
3	c58e3360-54f4-4611-9f7e-2fa6de72a527	nuevo	preparando	2026-12-04 20:09:42.780342-03	dfd21166-4e71-4f61-9129-395e69f772d8
4	c58e3360-54f4-4611-9f7e-2fa6de72a527	preparando	listo	2026-12-04 20:09:44.736303-03	dfd21166-4e71-4f61-9129-395e69f772d8
5	270e82f5-f207-4522-a4d2-8393e4be1e1a	nuevo	preparando	2026-12-04 20:09:50.881495-03	dfd21166-4e71-4f61-9129-395e69f772d8
6	c58e3360-54f4-4611-9f7e-2fa6de72a527	listo	cancelado	2026-12-04 20:09:51.80585-03	3e48deac-9672-4089-8718-47eedb8b61fb
7	270e82f5-f207-4522-a4d2-8393e4be1e1a	preparando	cancelado	2026-12-04 20:26:58.223819-03	3e48deac-9672-4089-8718-47eedb8b61fb
8	6163d05e-e570-4fd0-907c-9295930a7556	\N	nuevo	2026-12-04 20:27:26.803326-03	3e48deac-9672-4089-8718-47eedb8b61fb
9	6163d05e-e570-4fd0-907c-9295930a7556	nuevo	preparando	2026-12-04 20:32:09.172375-03	dfd21166-4e71-4f61-9129-395e69f772d8
10	6163d05e-e570-4fd0-907c-9295930a7556	preparando	listo	2026-12-04 20:35:23.837258-03	dfd21166-4e71-4f61-9129-395e69f772d8
11	c7ce1da2-07f1-42a7-87c2-fce20c81bcee	\N	nuevo	2026-12-04 20:47:47.617449-03	3e48deac-9672-4089-8718-47eedb8b61fb
12	23de0585-8964-49ed-9b55-97e3a68e6fe3	\N	nuevo	2026-12-04 20:47:50.591301-03	3e48deac-9672-4089-8718-47eedb8b61fb
13	c7ce1da2-07f1-42a7-87c2-fce20c81bcee	nuevo	preparando	2026-12-04 20:49:44.155162-03	dfd21166-4e71-4f61-9129-395e69f772d8
14	23de0585-8964-49ed-9b55-97e3a68e6fe3	nuevo	preparando	2026-12-04 20:49:50.893331-03	dfd21166-4e71-4f61-9129-395e69f772d8
15	c7ce1da2-07f1-42a7-87c2-fce20c81bcee	preparando	listo	2026-12-04 20:57:31.422813-03	dfd21166-4e71-4f61-9129-395e69f772d8
16	1549433e-8fe8-40c0-a6ff-a8968a274c89	\N	nuevo	2026-12-04 20:58:46.489141-03	3e48deac-9672-4089-8718-47eedb8b61fb
17	1549433e-8fe8-40c0-a6ff-a8968a274c89	nuevo	preparando	2026-12-04 21:04:05.444588-03	dfd21166-4e71-4f61-9129-395e69f772d8
18	23de0585-8964-49ed-9b55-97e3a68e6fe3	preparando	listo	2026-12-04 21:08:03.370366-03	dfd21166-4e71-4f61-9129-395e69f772d8
19	1549433e-8fe8-40c0-a6ff-a8968a274c89	preparando	listo	2026-12-04 21:19:10.8386-03	dfd21166-4e71-4f61-9129-395e69f772d8
20	61dde5b6-5117-43fb-8156-ab025e7210a0	\N	nuevo	2026-12-04 21:31:31.888334-03	3e48deac-9672-4089-8718-47eedb8b61fb
21	61dde5b6-5117-43fb-8156-ab025e7210a0	nuevo	preparando	2026-12-04 21:32:25.55031-03	dfd21166-4e71-4f61-9129-395e69f772d8
22	6163d05e-e570-4fd0-907c-9295930a7556	listo	entregado	2026-12-04 21:34:13.884189-03	3e48deac-9672-4089-8718-47eedb8b61fb
23	23de0585-8964-49ed-9b55-97e3a68e6fe3	listo	entregado	2026-12-04 21:34:26.946183-03	3e48deac-9672-4089-8718-47eedb8b61fb
24	275b52e4-6afe-4682-9dbe-56c987082593	\N	nuevo	2026-12-04 21:41:45.774462-03	3e48deac-9672-4089-8718-47eedb8b61fb
25	275b52e4-6afe-4682-9dbe-56c987082593	nuevo	preparando	2026-12-04 21:46:16.018837-03	dfd21166-4e71-4f61-9129-395e69f772d8
26	61dde5b6-5117-43fb-8156-ab025e7210a0	preparando	listo	2026-12-04 21:55:02.851674-03	dfd21166-4e71-4f61-9129-395e69f772d8
27	d7888068-dea1-4a31-afc7-850cd4d1aacb	\N	nuevo	2026-12-04 21:55:23.960689-03	3e48deac-9672-4089-8718-47eedb8b61fb
28	d7888068-dea1-4a31-afc7-850cd4d1aacb	nuevo	preparando	2026-12-04 21:56:40.273032-03	dfd21166-4e71-4f61-9129-395e69f772d8
29	1549433e-8fe8-40c0-a6ff-a8968a274c89	listo	entregado	2026-12-04 21:57:42.771182-03	3e48deac-9672-4089-8718-47eedb8b61fb
30	c7ce1da2-07f1-42a7-87c2-fce20c81bcee	listo	entregado	2026-12-04 21:58:08.799647-03	3e48deac-9672-4089-8718-47eedb8b61fb
31	275b52e4-6afe-4682-9dbe-56c987082593	preparando	listo	2026-12-04 22:01:01.888168-03	dfd21166-4e71-4f61-9129-395e69f772d8
32	d41f198c-fce2-4ac6-adee-c791989fd7bb	\N	nuevo	2026-12-04 22:02:24.346492-03	3e48deac-9672-4089-8718-47eedb8b61fb
33	6b745301-5d14-438a-8c35-e4ce52ebff05	\N	nuevo	2026-12-04 22:03:24.120675-03	3e48deac-9672-4089-8718-47eedb8b61fb
34	275b52e4-6afe-4682-9dbe-56c987082593	listo	entregado	2026-12-04 22:08:30.18921-03	3e48deac-9672-4089-8718-47eedb8b61fb
35	f46f4ba8-2686-4821-8d28-103f68f3054e	\N	nuevo	2026-12-04 22:12:11.026551-03	3e48deac-9672-4089-8718-47eedb8b61fb
36	d41f198c-fce2-4ac6-adee-c791989fd7bb	nuevo	preparando	2026-12-04 22:12:16.581001-03	dfd21166-4e71-4f61-9129-395e69f772d8
37	6b745301-5d14-438a-8c35-e4ce52ebff05	nuevo	preparando	2026-12-04 22:12:17.68796-03	dfd21166-4e71-4f61-9129-395e69f772d8
38	d7888068-dea1-4a31-afc7-850cd4d1aacb	preparando	listo	2026-12-04 22:13:10.644036-03	dfd21166-4e71-4f61-9129-395e69f772d8
39	f46f4ba8-2686-4821-8d28-103f68f3054e	nuevo	preparando	2026-12-04 22:14:17.258548-03	dfd21166-4e71-4f61-9129-395e69f772d8
40	61dde5b6-5117-43fb-8156-ab025e7210a0	listo	entregado	2026-12-04 22:15:16.338148-03	3e48deac-9672-4089-8718-47eedb8b61fb
41	d7888068-dea1-4a31-afc7-850cd4d1aacb	listo	entregado	2026-12-04 22:20:33.881664-03	3e48deac-9672-4089-8718-47eedb8b61fb
42	db5d260b-fa5a-42b3-b6c8-51403ae429cd	\N	nuevo	2026-12-04 22:23:47.548395-03	3e48deac-9672-4089-8718-47eedb8b61fb
43	db5d260b-fa5a-42b3-b6c8-51403ae429cd	nuevo	cancelado	2026-12-04 22:24:26.338415-03	3e48deac-9672-4089-8718-47eedb8b61fb
44	548e6d9a-eb2a-4454-810e-db0b824a7f26	\N	nuevo	2026-12-04 22:24:35.042604-03	3e48deac-9672-4089-8718-47eedb8b61fb
45	f46f887a-bfd8-42e0-9996-142476588aac	\N	nuevo	2026-12-04 22:25:37.438308-03	3e48deac-9672-4089-8718-47eedb8b61fb
46	548e6d9a-eb2a-4454-810e-db0b824a7f26	nuevo	preparando	2026-12-04 22:26:30.194968-03	dfd21166-4e71-4f61-9129-395e69f772d8
47	f46f887a-bfd8-42e0-9996-142476588aac	nuevo	preparando	2026-12-04 22:30:48.56607-03	dfd21166-4e71-4f61-9129-395e69f772d8
48	548e6d9a-eb2a-4454-810e-db0b824a7f26	preparando	listo	2026-12-04 22:35:29.212439-03	dfd21166-4e71-4f61-9129-395e69f772d8
49	6b745301-5d14-438a-8c35-e4ce52ebff05	preparando	listo	2026-12-04 22:38:00.108772-03	dfd21166-4e71-4f61-9129-395e69f772d8
50	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	\N	nuevo	2026-12-04 22:38:57.066278-03	3e48deac-9672-4089-8718-47eedb8b61fb
51	d41f198c-fce2-4ac6-adee-c791989fd7bb	preparando	listo	2026-12-04 22:39:18.362899-03	dfd21166-4e71-4f61-9129-395e69f772d8
52	d41f198c-fce2-4ac6-adee-c791989fd7bb	listo	entregado	2026-12-04 22:41:19.922271-03	3e48deac-9672-4089-8718-47eedb8b61fb
53	f46f4ba8-2686-4821-8d28-103f68f3054e	preparando	listo	2026-12-04 22:43:38.584248-03	dfd21166-4e71-4f61-9129-395e69f772d8
54	f46f4ba8-2686-4821-8d28-103f68f3054e	listo	entregado	2026-12-04 22:44:38.702677-03	3e48deac-9672-4089-8718-47eedb8b61fb
55	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	nuevo	preparando	2026-12-04 22:46:44.079986-03	dfd21166-4e71-4f61-9129-395e69f772d8
56	f46f887a-bfd8-42e0-9996-142476588aac	preparando	listo	2026-12-04 22:51:54.363721-03	dfd21166-4e71-4f61-9129-395e69f772d8
57	548e6d9a-eb2a-4454-810e-db0b824a7f26	listo	entregado	2026-12-04 22:52:06.276701-03	3e48deac-9672-4089-8718-47eedb8b61fb
58	6b745301-5d14-438a-8c35-e4ce52ebff05	listo	entregado	2026-12-04 22:52:12.326596-03	3e48deac-9672-4089-8718-47eedb8b61fb
59	f46f887a-bfd8-42e0-9996-142476588aac	listo	entregado	2026-12-04 22:58:00.479544-03	3e48deac-9672-4089-8718-47eedb8b61fb
60	998dc45c-bc70-492c-9105-fd5bd4f04f68	\N	nuevo	2026-12-04 23:05:01.349291-03	3e48deac-9672-4089-8718-47eedb8b61fb
61	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	preparando	listo	2026-12-04 23:05:15.340857-03	dfd21166-4e71-4f61-9129-395e69f772d8
62	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	listo	entregado	2026-12-04 23:09:16.828965-03	3e48deac-9672-4089-8718-47eedb8b61fb
63	998dc45c-bc70-492c-9105-fd5bd4f04f68	nuevo	preparando	2026-12-04 23:10:03.034297-03	dfd21166-4e71-4f61-9129-395e69f772d8
64	998dc45c-bc70-492c-9105-fd5bd4f04f68	preparando	listo	2026-12-04 23:25:41.240494-03	dfd21166-4e71-4f61-9129-395e69f772d8
65	998dc45c-bc70-492c-9105-fd5bd4f04f68	listo	entregado	2026-12-04 23:33:24.186767-03	3e48deac-9672-4089-8718-47eedb8b61fb
66	e7244c43-492b-4575-9480-60734e1467ed	\N	nuevo	2026-12-04 23:35:52.529394-03	3e48deac-9672-4089-8718-47eedb8b61fb
67	e7244c43-492b-4575-9480-60734e1467ed	nuevo	preparando	2026-12-04 23:36:27.530754-03	dfd21166-4e71-4f61-9129-395e69f772d8
68	e7244c43-492b-4575-9480-60734e1467ed	preparando	listo	2026-12-04 23:49:31.139725-03	dfd21166-4e71-4f61-9129-395e69f772d8
69	4433879f-121e-48b8-b992-ba8daf7deb72	\N	nuevo	2026-12-05 00:17:55.606994-03	3e48deac-9672-4089-8718-47eedb8b61fb
70	e7244c43-492b-4575-9480-60734e1467ed	listo	entregado	2026-12-05 00:33:51.112574-03	3e48deac-9672-4089-8718-47eedb8b61fb
71	4433879f-121e-48b8-b992-ba8daf7deb72	nuevo	listo	2026-12-05 00:34:42.913199-03	3e48deac-9672-4089-8718-47eedb8b61fb
72	4433879f-121e-48b8-b992-ba8daf7deb72	listo	entregado	2026-12-05 00:34:44.338929-03	3e48deac-9672-4089-8718-47eedb8b61fb
73	4f6e0118-d074-4f34-8dfa-1556ca381547	\N	entregado	2026-12-05 01:13:09.895098-03	3e48deac-9672-4089-8718-47eedb8b61fb
74	145e7f9f-6748-4af2-8c4c-4001b1df3625	\N	listo	2026-12-05 01:16:08.528757-03	3e48deac-9672-4089-8718-47eedb8b61fb
75	145e7f9f-6748-4af2-8c4c-4001b1df3625	listo	entregado	2026-12-05 01:16:10.741666-03	3e48deac-9672-4089-8718-47eedb8b61fb
76	8e2c8dfb-255a-4df5-ba9f-2ec449d42f6e	\N	nuevo	2026-12-05 04:18:19.584183-03	3e48deac-9672-4089-8718-47eedb8b61fb
77	82529d94-7ec5-4986-96c1-b858b792466b	\N	nuevo	2026-12-05 04:45:44.205581-03	3e48deac-9672-4089-8718-47eedb8b61fb
78	e159cae4-8ecd-4d65-bf93-104a76980912	\N	nuevo	2026-12-05 21:04:30.661235-03	3e48deac-9672-4089-8718-47eedb8b61fb
79	e159cae4-8ecd-4d65-bf93-104a76980912	nuevo	preparando	2026-12-05 21:05:55.563167-03	dfd21166-4e71-4f61-9129-395e69f772d8
80	e159cae4-8ecd-4d65-bf93-104a76980912	preparando	listo	2026-12-05 21:26:20.921861-03	dfd21166-4e71-4f61-9129-395e69f772d8
81	e159cae4-8ecd-4d65-bf93-104a76980912	listo	entregado	2026-12-05 22:05:06.354902-03	3e48deac-9672-4089-8718-47eedb8b61fb
82	b59b969f-fc02-462f-be24-d6b1ef642f2d	\N	nuevo	2026-12-05 22:05:14.80168-03	3e48deac-9672-4089-8718-47eedb8b61fb
83	b59b969f-fc02-462f-be24-d6b1ef642f2d	nuevo	preparando	2026-12-05 22:05:52.894936-03	dfd21166-4e71-4f61-9129-395e69f772d8
84	ece158db-dc77-406c-9830-a63d6cc9c123	\N	nuevo	2026-12-05 22:09:45.329267-03	3e48deac-9672-4089-8718-47eedb8b61fb
85	ece158db-dc77-406c-9830-a63d6cc9c123	nuevo	preparando	2026-12-05 22:10:40.265676-03	dfd21166-4e71-4f61-9129-395e69f772d8
86	b59b969f-fc02-462f-be24-d6b1ef642f2d	preparando	listo	2026-12-05 22:18:28.76744-03	dfd21166-4e71-4f61-9129-395e69f772d8
87	ece158db-dc77-406c-9830-a63d6cc9c123	preparando	listo	2026-12-05 22:24:14.658315-03	dfd21166-4e71-4f61-9129-395e69f772d8
88	ece158db-dc77-406c-9830-a63d6cc9c123	listo	entregado	2026-12-05 22:25:47.501604-03	3e48deac-9672-4089-8718-47eedb8b61fb
89	b59b969f-fc02-462f-be24-d6b1ef642f2d	listo	entregado	2026-12-05 22:26:15.37582-03	3e48deac-9672-4089-8718-47eedb8b61fb
90	f92cbd00-2544-426f-9dc5-7fd3df709cd1	\N	nuevo	2026-12-05 22:29:13.650301-03	3e48deac-9672-4089-8718-47eedb8b61fb
91	f92cbd00-2544-426f-9dc5-7fd3df709cd1	nuevo	preparando	2026-12-05 22:31:50.185688-03	dfd21166-4e71-4f61-9129-395e69f772d8
92	f92cbd00-2544-426f-9dc5-7fd3df709cd1	preparando	listo	2026-12-05 22:39:15.548085-03	dfd21166-4e71-4f61-9129-395e69f772d8
93	f92cbd00-2544-426f-9dc5-7fd3df709cd1	listo	entregado	2026-12-05 22:51:59.834164-03	3e48deac-9672-4089-8718-47eedb8b61fb
94	e1d1af5c-726b-4900-af4a-07457ba53a29	\N	nuevo	2026-12-05 22:52:10.541208-03	3e48deac-9672-4089-8718-47eedb8b61fb
95	e1d1af5c-726b-4900-af4a-07457ba53a29	nuevo	preparando	2026-12-05 22:53:12.424538-03	dfd21166-4e71-4f61-9129-395e69f772d8
96	e1d1af5c-726b-4900-af4a-07457ba53a29	preparando	listo	2026-12-05 23:04:21.816069-03	dfd21166-4e71-4f61-9129-395e69f772d8
97	e1d1af5c-726b-4900-af4a-07457ba53a29	listo	entregado	2026-12-05 23:07:07.626534-03	3e48deac-9672-4089-8718-47eedb8b61fb
98	6eb7d0ec-6f55-46dd-8468-dc1b9ec331c8	\N	nuevo	2026-12-05 23:29:19.146703-03	3e48deac-9672-4089-8718-47eedb8b61fb
99	6eb7d0ec-6f55-46dd-8468-dc1b9ec331c8	nuevo	preparando	2026-12-05 23:30:20.029275-03	dfd21166-4e71-4f61-9129-395e69f772d8
100	6eb7d0ec-6f55-46dd-8468-dc1b9ec331c8	preparando	listo	2026-12-05 23:40:35.150005-03	dfd21166-4e71-4f61-9129-395e69f772d8
101	6eb7d0ec-6f55-46dd-8468-dc1b9ec331c8	listo	entregado	2026-12-06 00:09:52.009681-03	3e48deac-9672-4089-8718-47eedb8b61fb
102	962a86dd-c7c0-4f21-84dd-c02c59f6bb17	\N	nuevo	2026-12-06 00:19:11.369291-03	3e48deac-9672-4089-8718-47eedb8b61fb
103	962a86dd-c7c0-4f21-84dd-c02c59f6bb17	nuevo	preparando	2026-12-06 00:21:05.021363-03	dfd21166-4e71-4f61-9129-395e69f772d8
104	962a86dd-c7c0-4f21-84dd-c02c59f6bb17	preparando	listo	2026-12-06 00:30:51.12531-03	dfd21166-4e71-4f61-9129-395e69f772d8
105	962a86dd-c7c0-4f21-84dd-c02c59f6bb17	listo	entregado	2026-12-06 00:31:52.377933-03	3e48deac-9672-4089-8718-47eedb8b61fb
106	6633ceeb-66cc-404e-8c9c-d4b1df211d97	\N	nuevo	2026-12-06 00:48:54.269753-03	3e48deac-9672-4089-8718-47eedb8b61fb
107	6633ceeb-66cc-404e-8c9c-d4b1df211d97	nuevo	preparando	2026-12-06 00:50:01.237407-03	dfd21166-4e71-4f61-9129-395e69f772d8
108	6633ceeb-66cc-404e-8c9c-d4b1df211d97	preparando	listo	2026-12-06 01:03:44.90955-03	dfd21166-4e71-4f61-9129-395e69f772d8
109	3948437a-cf04-44c3-a41b-828fe5de2961	\N	entregado	2026-12-06 01:20:41.340091-03	3e48deac-9672-4089-8718-47eedb8b61fb
110	6633ceeb-66cc-404e-8c9c-d4b1df211d97	listo	entregado	2026-12-06 01:20:55.643622-03	3e48deac-9672-4089-8718-47eedb8b61fb
111	4670a26c-d7f7-46d9-9174-cc9e42d841a6	\N	nuevo	2026-12-06 21:29:10.55973-03	3e48deac-9672-4089-8718-47eedb8b61fb
112	4670a26c-d7f7-46d9-9174-cc9e42d841a6	nuevo	preparando	2026-12-06 21:29:51.997906-03	dfd21166-4e71-4f61-9129-395e69f772d8
113	4670a26c-d7f7-46d9-9174-cc9e42d841a6	preparando	listo	2026-12-06 21:42:46.073358-03	dfd21166-4e71-4f61-9129-395e69f772d8
114	4670a26c-d7f7-46d9-9174-cc9e42d841a6	listo	entregado	2026-12-06 21:50:12.308937-03	3e48deac-9672-4089-8718-47eedb8b61fb
115	bf043313-4f07-435d-9b94-cd948d926506	\N	nuevo	2026-12-06 21:54:38.965583-03	3e48deac-9672-4089-8718-47eedb8b61fb
116	bf043313-4f07-435d-9b94-cd948d926506	nuevo	preparando	2026-12-06 21:54:45.607242-03	dfd21166-4e71-4f61-9129-395e69f772d8
117	94d60b69-68ec-4fc8-bd84-e0f283a66aef	\N	nuevo	2026-12-06 22:00:29.640897-03	3e48deac-9672-4089-8718-47eedb8b61fb
118	94d60b69-68ec-4fc8-bd84-e0f283a66aef	nuevo	preparando	2026-12-06 22:01:00.72664-03	dfd21166-4e71-4f61-9129-395e69f772d8
119	bf043313-4f07-435d-9b94-cd948d926506	preparando	listo	2026-12-06 22:01:57.657413-03	dfd21166-4e71-4f61-9129-395e69f772d8
120	94d60b69-68ec-4fc8-bd84-e0f283a66aef	preparando	listo	2026-12-06 22:14:10.354408-03	dfd21166-4e71-4f61-9129-395e69f772d8
121	cb09444d-06c4-477c-9fdb-605ae193f013	\N	nuevo	2026-12-06 22:15:26.575024-03	3e48deac-9672-4089-8718-47eedb8b61fb
122	cb09444d-06c4-477c-9fdb-605ae193f013	nuevo	preparando	2026-12-06 22:15:56.29963-03	dfd21166-4e71-4f61-9129-395e69f772d8
123	cb09444d-06c4-477c-9fdb-605ae193f013	preparando	listo	2026-12-06 22:25:07.62529-03	dfd21166-4e71-4f61-9129-395e69f772d8
124	94d60b69-68ec-4fc8-bd84-e0f283a66aef	listo	entregado	2026-12-06 22:28:19.695869-03	3e48deac-9672-4089-8718-47eedb8b61fb
125	bf043313-4f07-435d-9b94-cd948d926506	listo	entregado	2026-12-06 22:28:22.08116-03	3e48deac-9672-4089-8718-47eedb8b61fb
126	963fb84d-17e2-4770-a74d-59dacee5a4ea	\N	nuevo	2026-12-06 23:13:00.671247-03	3e48deac-9672-4089-8718-47eedb8b61fb
127	963fb84d-17e2-4770-a74d-59dacee5a4ea	nuevo	preparando	2026-12-06 23:14:18.061964-03	dfd21166-4e71-4f61-9129-395e69f772d8
128	822198c9-d01d-4672-b07e-472b55d3e801	\N	nuevo	2026-12-06 23:14:38.682895-03	3e48deac-9672-4089-8718-47eedb8b61fb
129	cb09444d-06c4-477c-9fdb-605ae193f013	listo	entregado	2026-12-06 23:15:55.507313-03	3e48deac-9672-4089-8718-47eedb8b61fb
130	822198c9-d01d-4672-b07e-472b55d3e801	nuevo	preparando	2026-12-06 23:19:36.500987-03	dfd21166-4e71-4f61-9129-395e69f772d8
131	963fb84d-17e2-4770-a74d-59dacee5a4ea	preparando	listo	2026-12-06 23:23:01.202803-03	dfd21166-4e71-4f61-9129-395e69f772d8
132	822198c9-d01d-4672-b07e-472b55d3e801	preparando	listo	2026-12-06 23:35:37.837147-03	dfd21166-4e71-4f61-9129-395e69f772d8
133	5bafd64d-ca53-4a96-a39f-b559a59dd473	\N	nuevo	2026-12-06 23:41:43.598325-03	3e48deac-9672-4089-8718-47eedb8b61fb
134	5bafd64d-ca53-4a96-a39f-b559a59dd473	nuevo	preparando	2026-12-06 23:43:40.551284-03	dfd21166-4e71-4f61-9129-395e69f772d8
135	5bafd64d-ca53-4a96-a39f-b559a59dd473	preparando	listo	2026-12-06 23:48:32.780895-03	dfd21166-4e71-4f61-9129-395e69f772d8
136	822198c9-d01d-4672-b07e-472b55d3e801	listo	entregado	2026-12-06 23:58:22.369443-03	3e48deac-9672-4089-8718-47eedb8b61fb
137	5bafd64d-ca53-4a96-a39f-b559a59dd473	listo	entregado	2026-12-07 00:05:29.791615-03	3e48deac-9672-4089-8718-47eedb8b61fb
138	963fb84d-17e2-4770-a74d-59dacee5a4ea	listo	entregado	2026-12-07 00:30:36.0763-03	3e48deac-9672-4089-8718-47eedb8b61fb
139	82ca4b94-b384-4915-ac24-38ceea47f69b	\N	nuevo	2026-12-07 00:44:57.907108-03	3e48deac-9672-4089-8718-47eedb8b61fb
140	82ca4b94-b384-4915-ac24-38ceea47f69b	nuevo	preparando	2026-12-07 00:46:59.116508-03	dfd21166-4e71-4f61-9129-395e69f772d8
141	a0d69563-38ac-4ad0-83f3-e314ee36bb40	\N	nuevo	2026-12-07 00:55:08.867672-03	3e48deac-9672-4089-8718-47eedb8b61fb
142	a0d69563-38ac-4ad0-83f3-e314ee36bb40	nuevo	preparando	2026-12-07 00:55:18.844311-03	dfd21166-4e71-4f61-9129-395e69f772d8
143	a0d69563-38ac-4ad0-83f3-e314ee36bb40	preparando	listo	2026-12-07 00:56:42.997107-03	dfd21166-4e71-4f61-9129-395e69f772d8
144	82ca4b94-b384-4915-ac24-38ceea47f69b	preparando	listo	2026-12-07 00:57:51.053327-03	dfd21166-4e71-4f61-9129-395e69f772d8
145	a0d69563-38ac-4ad0-83f3-e314ee36bb40	listo	entregado	2026-12-07 01:12:35.151653-03	3e48deac-9672-4089-8718-47eedb8b61fb
146	82ca4b94-b384-4915-ac24-38ceea47f69b	listo	entregado	2026-12-07 01:12:35.69399-03	3e48deac-9672-4089-8718-47eedb8b61fb
147	cda4e1af-1efe-41cb-b276-eea3b911b9a7	\N	nuevo	2026-12-07 20:59:27.615336-03	3e48deac-9672-4089-8718-47eedb8b61fb
148	cda4e1af-1efe-41cb-b276-eea3b911b9a7	nuevo	preparando	2026-12-07 21:06:39.686481-03	dfd21166-4e71-4f61-9129-395e69f772d8
149	e2cbff0b-cd95-4405-ab48-fafc59a2f76f	\N	nuevo	2026-12-07 21:11:03.300225-03	3e48deac-9672-4089-8718-47eedb8b61fb
150	cda4e1af-1efe-41cb-b276-eea3b911b9a7	preparando	listo	2026-12-07 21:19:26.447426-03	dfd21166-4e71-4f61-9129-395e69f772d8
151	e2cbff0b-cd95-4405-ab48-fafc59a2f76f	nuevo	preparando	2026-12-07 21:19:27.392161-03	dfd21166-4e71-4f61-9129-395e69f772d8
152	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	\N	nuevo	2026-12-07 21:27:15.190789-03	3e48deac-9672-4089-8718-47eedb8b61fb
153	cda4e1af-1efe-41cb-b276-eea3b911b9a7	listo	entregado	2026-12-07 21:34:08.070875-03	3e48deac-9672-4089-8718-47eedb8b61fb
154	e2cbff0b-cd95-4405-ab48-fafc59a2f76f	preparando	listo	2026-12-07 21:38:29.704849-03	dfd21166-4e71-4f61-9129-395e69f772d8
155	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	nuevo	preparando	2026-12-07 21:38:44.276182-03	dfd21166-4e71-4f61-9129-395e69f772d8
156	e2cbff0b-cd95-4405-ab48-fafc59a2f76f	listo	entregado	2026-12-07 21:42:33.240931-03	3e48deac-9672-4089-8718-47eedb8b61fb
157	a5525f72-f442-481b-b284-13f626418b15	\N	nuevo	2026-12-07 21:47:28.176898-03	3e48deac-9672-4089-8718-47eedb8b61fb
158	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	preparando	listo	2026-12-07 21:52:17.929251-03	dfd21166-4e71-4f61-9129-395e69f772d8
159	a5525f72-f442-481b-b284-13f626418b15	nuevo	preparando	2026-12-07 21:52:18.925037-03	dfd21166-4e71-4f61-9129-395e69f772d8
160	a5525f72-f442-481b-b284-13f626418b15	preparando	listo	2026-12-07 22:02:06.974138-03	dfd21166-4e71-4f61-9129-395e69f772d8
161	aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	\N	nuevo	2026-12-07 22:06:53.630438-03	3e48deac-9672-4089-8718-47eedb8b61fb
162	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	listo	entregado	2026-12-07 22:07:22.806729-03	3e48deac-9672-4089-8718-47eedb8b61fb
163	aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	nuevo	preparando	2026-12-07 22:11:48.39081-03	dfd21166-4e71-4f61-9129-395e69f772d8
164	aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	preparando	listo	2026-12-07 22:14:22.930596-03	dfd21166-4e71-4f61-9129-395e69f772d8
165	a5525f72-f442-481b-b284-13f626418b15	listo	entregado	2026-12-07 22:30:41.094222-03	3e48deac-9672-4089-8718-47eedb8b61fb
166	aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	listo	entregado	2026-12-07 22:31:12.971347-03	3e48deac-9672-4089-8718-47eedb8b61fb
167	ad1a0c1e-c053-4bb0-8a65-db49eef61a7f	\N	nuevo	2026-12-07 22:38:16.108992-03	3e48deac-9672-4089-8718-47eedb8b61fb
168	ad1a0c1e-c053-4bb0-8a65-db49eef61a7f	nuevo	cancelado	2026-12-07 22:38:28.283471-03	3e48deac-9672-4089-8718-47eedb8b61fb
169	725fc272-338c-4528-9028-b39124bc3653	\N	nuevo	2026-12-07 22:38:40.665145-03	3e48deac-9672-4089-8718-47eedb8b61fb
170	725fc272-338c-4528-9028-b39124bc3653	nuevo	preparando	2026-12-07 22:38:47.258901-03	dfd21166-4e71-4f61-9129-395e69f772d8
171	db44257a-4652-4ebf-b2c4-cd861c5e0484	\N	nuevo	2026-12-07 22:44:07.855618-03	3e48deac-9672-4089-8718-47eedb8b61fb
172	db44257a-4652-4ebf-b2c4-cd861c5e0484	nuevo	preparando	2026-12-07 22:44:18.887154-03	dfd21166-4e71-4f61-9129-395e69f772d8
173	725fc272-338c-4528-9028-b39124bc3653	preparando	listo	2026-12-07 22:51:01.039323-03	dfd21166-4e71-4f61-9129-395e69f772d8
174	725fc272-338c-4528-9028-b39124bc3653	listo	entregado	2026-12-07 22:55:21.849183-03	3e48deac-9672-4089-8718-47eedb8b61fb
175	db44257a-4652-4ebf-b2c4-cd861c5e0484	preparando	listo	2026-12-07 22:57:02.181966-03	dfd21166-4e71-4f61-9129-395e69f772d8
176	db44257a-4652-4ebf-b2c4-cd861c5e0484	listo	entregado	2026-12-07 23:07:22.127979-03	3e48deac-9672-4089-8718-47eedb8b61fb
177	2a74eeb1-ba1f-47a0-9967-56cd88b6f98a	\N	nuevo	2026-12-08 00:00:48.325578-03	3e48deac-9672-4089-8718-47eedb8b61fb
178	2a74eeb1-ba1f-47a0-9967-56cd88b6f98a	nuevo	preparando	2026-12-08 00:01:25.255202-03	dfd21166-4e71-4f61-9129-395e69f772d8
179	2a74eeb1-ba1f-47a0-9967-56cd88b6f98a	preparando	listo	2026-12-08 00:29:09.942625-03	dfd21166-4e71-4f61-9129-395e69f772d8
180	0e50894c-5a51-4e54-90d6-b74470bb80f8	\N	nuevo	2026-12-08 00:42:02.833388-03	3e48deac-9672-4089-8718-47eedb8b61fb
181	0e50894c-5a51-4e54-90d6-b74470bb80f8	nuevo	preparando	2026-12-08 00:42:40.563772-03	dfd21166-4e71-4f61-9129-395e69f772d8
182	2a74eeb1-ba1f-47a0-9967-56cd88b6f98a	listo	cancelado	2026-12-08 00:45:07.897973-03	3e48deac-9672-4089-8718-47eedb8b61fb
183	67360aaf-3ce8-4332-aeae-c17ba74d841f	\N	nuevo	2026-12-08 00:45:43.384211-03	3e48deac-9672-4089-8718-47eedb8b61fb
184	67360aaf-3ce8-4332-aeae-c17ba74d841f	nuevo	listo	2026-12-08 00:45:52.159131-03	3e48deac-9672-4089-8718-47eedb8b61fb
185	67360aaf-3ce8-4332-aeae-c17ba74d841f	listo	entregado	2026-12-08 00:45:53.402242-03	3e48deac-9672-4089-8718-47eedb8b61fb
186	0e50894c-5a51-4e54-90d6-b74470bb80f8	preparando	listo	2026-12-08 00:53:53.007126-03	dfd21166-4e71-4f61-9129-395e69f772d8
187	0e50894c-5a51-4e54-90d6-b74470bb80f8	listo	entregado	2026-12-08 00:53:55.174022-03	3e48deac-9672-4089-8718-47eedb8b61fb
188	328ee2e9-b5ab-40d6-9c04-7234867e41ba	\N	nuevo	2026-12-08 00:54:08.272372-03	3e48deac-9672-4089-8718-47eedb8b61fb
189	328ee2e9-b5ab-40d6-9c04-7234867e41ba	nuevo	preparando	2026-12-08 00:54:15.617856-03	dfd21166-4e71-4f61-9129-395e69f772d8
190	328ee2e9-b5ab-40d6-9c04-7234867e41ba	preparando	listo	2026-12-08 01:01:55.847844-03	dfd21166-4e71-4f61-9129-395e69f772d8
191	04cc0a39-e1e6-41df-8597-10c4b7b713e5	\N	nuevo	2026-12-08 01:04:42.457689-03	3e48deac-9672-4089-8718-47eedb8b61fb
192	04cc0a39-e1e6-41df-8597-10c4b7b713e5	nuevo	preparando	2026-12-08 01:04:44.050048-03	dfd21166-4e71-4f61-9129-395e69f772d8
193	04cc0a39-e1e6-41df-8597-10c4b7b713e5	preparando	listo	2026-12-08 01:04:44.990829-03	dfd21166-4e71-4f61-9129-395e69f772d8
194	04cc0a39-e1e6-41df-8597-10c4b7b713e5	listo	entregado	2026-12-08 01:04:57.157536-03	3e48deac-9672-4089-8718-47eedb8b61fb
195	328ee2e9-b5ab-40d6-9c04-7234867e41ba	listo	entregado	2026-12-08 01:08:04.582498-03	3e48deac-9672-4089-8718-47eedb8b61fb
196	fb43e428-3eab-4093-ab30-ae6d482e890a	\N	nuevo	2026-12-08 21:36:15.870703-03	3e48deac-9672-4089-8718-47eedb8b61fb
197	fb43e428-3eab-4093-ab30-ae6d482e890a	nuevo	preparando	2026-12-08 21:36:48.080721-03	dfd21166-4e71-4f61-9129-395e69f772d8
198	fb43e428-3eab-4093-ab30-ae6d482e890a	preparando	listo	2026-12-08 21:43:39.952191-03	dfd21166-4e71-4f61-9129-395e69f772d8
199	fb43e428-3eab-4093-ab30-ae6d482e890a	listo	entregado	2026-12-08 21:53:28.584653-03	3e48deac-9672-4089-8718-47eedb8b61fb
200	fef93d94-5212-4220-9c0e-100fcbb44757	\N	nuevo	2026-12-08 21:55:00.031115-03	3e48deac-9672-4089-8718-47eedb8b61fb
201	fef93d94-5212-4220-9c0e-100fcbb44757	nuevo	preparando	2026-12-08 21:55:04.744879-03	dfd21166-4e71-4f61-9129-395e69f772d8
202	fef93d94-5212-4220-9c0e-100fcbb44757	preparando	listo	2026-12-08 21:58:47.256587-03	dfd21166-4e71-4f61-9129-395e69f772d8
203	1802301d-5904-4e87-8b11-b97aefd3464c	\N	nuevo	2026-12-08 22:09:46.009763-03	3e48deac-9672-4089-8718-47eedb8b61fb
204	1802301d-5904-4e87-8b11-b97aefd3464c	nuevo	preparando	2026-12-08 22:10:02.680938-03	dfd21166-4e71-4f61-9129-395e69f772d8
205	fef93d94-5212-4220-9c0e-100fcbb44757	listo	entregado	2026-12-08 22:18:53.153275-03	3e48deac-9672-4089-8718-47eedb8b61fb
206	1802301d-5904-4e87-8b11-b97aefd3464c	preparando	listo	2026-12-08 22:19:23.29431-03	dfd21166-4e71-4f61-9129-395e69f772d8
207	1802301d-5904-4e87-8b11-b97aefd3464c	listo	entregado	2026-12-08 22:37:32.009703-03	3e48deac-9672-4089-8718-47eedb8b61fb
208	df4f7c9e-7517-4a21-b3de-db0bd603dbe4	\N	nuevo	2026-12-08 22:48:01.778352-03	3e48deac-9672-4089-8718-47eedb8b61fb
209	df4f7c9e-7517-4a21-b3de-db0bd603dbe4	nuevo	preparando	2026-12-08 22:48:16.871695-03	dfd21166-4e71-4f61-9129-395e69f772d8
210	df4f7c9e-7517-4a21-b3de-db0bd603dbe4	preparando	listo	2026-12-08 22:54:39.840553-03	dfd21166-4e71-4f61-9129-395e69f772d8
211	df4f7c9e-7517-4a21-b3de-db0bd603dbe4	listo	entregado	2026-12-08 23:12:57.994868-03	3e48deac-9672-4089-8718-47eedb8b61fb
212	064a63ce-4aed-438a-b42a-02f841b5b29a	\N	nuevo	2026-12-09 00:21:06.674505-03	3e48deac-9672-4089-8718-47eedb8b61fb
213	064a63ce-4aed-438a-b42a-02f841b5b29a	nuevo	preparando	2026-12-09 00:22:04.370315-03	dfd21166-4e71-4f61-9129-395e69f772d8
214	064a63ce-4aed-438a-b42a-02f841b5b29a	preparando	listo	2026-12-09 00:28:32.362799-03	dfd21166-4e71-4f61-9129-395e69f772d8
215	6210b15c-c5d3-4bae-af75-1a5f20e19f8b	\N	nuevo	2026-12-09 00:29:18.432801-03	3e48deac-9672-4089-8718-47eedb8b61fb
216	452fdd5d-a50e-4253-92d5-16afbebc9d46	\N	nuevo	2026-12-09 00:29:26.626491-03	3e48deac-9672-4089-8718-47eedb8b61fb
217	452fdd5d-a50e-4253-92d5-16afbebc9d46	nuevo	preparando	2026-12-09 00:29:55.066072-03	dfd21166-4e71-4f61-9129-395e69f772d8
218	6210b15c-c5d3-4bae-af75-1a5f20e19f8b	nuevo	preparando	2026-12-09 00:29:55.647673-03	dfd21166-4e71-4f61-9129-395e69f772d8
219	6210b15c-c5d3-4bae-af75-1a5f20e19f8b	preparando	listo	2026-12-09 00:32:40.003627-03	dfd21166-4e71-4f61-9129-395e69f772d8
220	452fdd5d-a50e-4253-92d5-16afbebc9d46	preparando	listo	2026-12-09 00:32:41.234867-03	dfd21166-4e71-4f61-9129-395e69f772d8
221	064a63ce-4aed-438a-b42a-02f841b5b29a	listo	entregado	2026-12-09 00:39:09.965171-03	3e48deac-9672-4089-8718-47eedb8b61fb
222	6210b15c-c5d3-4bae-af75-1a5f20e19f8b	listo	entregado	2026-12-09 00:45:08.791703-03	3e48deac-9672-4089-8718-47eedb8b61fb
223	452fdd5d-a50e-4253-92d5-16afbebc9d46	listo	entregado	2026-12-09 00:45:09.960789-03	3e48deac-9672-4089-8718-47eedb8b61fb
224	36c8301e-a3c4-4f9f-9481-446e44e0e957	\N	nuevo	2026-12-09 21:45:55.498623-03	3e48deac-9672-4089-8718-47eedb8b61fb
225	36c8301e-a3c4-4f9f-9481-446e44e0e957	nuevo	preparando	2026-12-09 21:46:39.561857-03	dfd21166-4e71-4f61-9129-395e69f772d8
226	36c8301e-a3c4-4f9f-9481-446e44e0e957	preparando	listo	2026-12-09 21:50:52.703115-03	dfd21166-4e71-4f61-9129-395e69f772d8
227	d94c246c-5990-48f9-9208-066ebc3e8e25	\N	nuevo	2026-12-09 22:09:34.693239-03	3e48deac-9672-4089-8718-47eedb8b61fb
228	d94c246c-5990-48f9-9208-066ebc3e8e25	nuevo	preparando	2026-12-09 22:09:45.960694-03	dfd21166-4e71-4f61-9129-395e69f772d8
229	955c93f5-3537-4a98-a28e-7fea732e9214	\N	nuevo	2026-12-09 22:10:44.591704-03	3e48deac-9672-4089-8718-47eedb8b61fb
230	955c93f5-3537-4a98-a28e-7fea732e9214	nuevo	preparando	2026-12-09 22:13:32.086199-03	dfd21166-4e71-4f61-9129-395e69f772d8
231	955c93f5-3537-4a98-a28e-7fea732e9214	preparando	listo	2026-12-09 22:13:33.462803-03	dfd21166-4e71-4f61-9129-395e69f772d8
232	d94c246c-5990-48f9-9208-066ebc3e8e25	preparando	listo	2026-12-09 22:16:40.550046-03	dfd21166-4e71-4f61-9129-395e69f772d8
233	d94c246c-5990-48f9-9208-066ebc3e8e25	listo	entregado	2026-12-09 22:18:59.530684-03	3e48deac-9672-4089-8718-47eedb8b61fb
234	36c8301e-a3c4-4f9f-9481-446e44e0e957	listo	entregado	2026-12-09 22:19:12.154544-03	3e48deac-9672-4089-8718-47eedb8b61fb
235	17c53375-0592-4140-9ee9-556c6f69aae5	\N	nuevo	2026-12-09 22:19:18.282422-03	3e48deac-9672-4089-8718-47eedb8b61fb
236	dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	\N	nuevo	2026-12-09 22:25:35.992456-03	3e48deac-9672-4089-8718-47eedb8b61fb
237	17c53375-0592-4140-9ee9-556c6f69aae5	nuevo	preparando	2026-12-09 22:28:51.007807-03	dfd21166-4e71-4f61-9129-395e69f772d8
238	17c53375-0592-4140-9ee9-556c6f69aae5	preparando	listo	2026-12-09 22:28:52.571514-03	dfd21166-4e71-4f61-9129-395e69f772d8
239	dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	nuevo	preparando	2026-12-09 22:28:55.3333-03	dfd21166-4e71-4f61-9129-395e69f772d8
240	9aac3283-a5ad-4029-8b9d-52fd54314918	\N	nuevo	2026-12-09 22:33:44.570178-03	3e48deac-9672-4089-8718-47eedb8b61fb
241	9aac3283-a5ad-4029-8b9d-52fd54314918	nuevo	preparando	2026-12-09 22:36:33.539006-03	dfd21166-4e71-4f61-9129-395e69f772d8
242	6f954856-a1c2-461a-827a-dd05afffce56	\N	nuevo	2026-12-09 22:44:34.109854-03	3e48deac-9672-4089-8718-47eedb8b61fb
243	dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	preparando	listo	2026-12-09 22:45:10.160034-03	dfd21166-4e71-4f61-9129-395e69f772d8
244	9aac3283-a5ad-4029-8b9d-52fd54314918	preparando	listo	2026-12-09 22:45:16.750572-03	dfd21166-4e71-4f61-9129-395e69f772d8
245	2b1e31c2-5b0b-4a78-a37c-8570d5a64300	\N	nuevo	2026-12-09 22:45:44.096479-03	3e48deac-9672-4089-8718-47eedb8b61fb
246	6f954856-a1c2-461a-827a-dd05afffce56	nuevo	preparando	2026-12-09 22:52:12.35737-03	dfd21166-4e71-4f61-9129-395e69f772d8
247	6f954856-a1c2-461a-827a-dd05afffce56	preparando	listo	2026-12-09 22:52:13.229039-03	dfd21166-4e71-4f61-9129-395e69f772d8
248	2b1e31c2-5b0b-4a78-a37c-8570d5a64300	nuevo	preparando	2026-12-09 22:52:14.342872-03	dfd21166-4e71-4f61-9129-395e69f772d8
249	2b1e31c2-5b0b-4a78-a37c-8570d5a64300	preparando	listo	2026-12-09 22:52:15.371201-03	dfd21166-4e71-4f61-9129-395e69f772d8
250	955c93f5-3537-4a98-a28e-7fea732e9214	listo	entregado	2026-12-09 22:56:52.069547-03	3e48deac-9672-4089-8718-47eedb8b61fb
251	17c53375-0592-4140-9ee9-556c6f69aae5	listo	entregado	2026-12-09 22:56:52.772276-03	3e48deac-9672-4089-8718-47eedb8b61fb
252	dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	listo	entregado	2026-12-09 22:56:58.326447-03	3e48deac-9672-4089-8718-47eedb8b61fb
253	9aac3283-a5ad-4029-8b9d-52fd54314918	listo	entregado	2026-12-09 22:57:21.450968-03	3e48deac-9672-4089-8718-47eedb8b61fb
254	6f954856-a1c2-461a-827a-dd05afffce56	listo	entregado	2026-12-09 23:06:36.666295-03	3e48deac-9672-4089-8718-47eedb8b61fb
255	2b1e31c2-5b0b-4a78-a37c-8570d5a64300	listo	entregado	2026-12-09 23:07:41.609555-03	3e48deac-9672-4089-8718-47eedb8b61fb
256	45fa89b7-ed47-4c23-924f-b690b42ce455	\N	nuevo	2026-12-10 01:24:30.097734-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
257	45fa89b7-ed47-4c23-924f-b690b42ce455	nuevo	preparando	2026-12-10 01:24:32.27332-03	dfd21166-4e71-4f61-9129-395e69f772d8
258	45fa89b7-ed47-4c23-924f-b690b42ce455	preparando	listo	2026-12-10 01:24:33.173877-03	dfd21166-4e71-4f61-9129-395e69f772d8
259	121df8c6-338c-4ac3-ba11-9f106f96af8a	\N	nuevo	2026-12-10 01:25:59.575201-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
260	121df8c6-338c-4ac3-ba11-9f106f96af8a	nuevo	preparando	2026-12-10 01:26:17.592432-03	dfd21166-4e71-4f61-9129-395e69f772d8
261	121df8c6-338c-4ac3-ba11-9f106f96af8a	preparando	listo	2026-12-10 01:26:18.686178-03	dfd21166-4e71-4f61-9129-395e69f772d8
262	b65933bd-2828-46af-91cc-2243f4f51faf	\N	entregado	2026-12-10 01:29:03.024114-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
263	d0a493ee-d6d5-48ab-b322-7846eb354798	\N	nuevo	2026-12-10 01:47:01.505399-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
264	d0a493ee-d6d5-48ab-b322-7846eb354798	nuevo	preparando	2026-12-10 01:48:43.243272-03	dfd21166-4e71-4f61-9129-395e69f772d8
265	d0a493ee-d6d5-48ab-b322-7846eb354798	preparando	listo	2026-12-10 01:48:44.126106-03	dfd21166-4e71-4f61-9129-395e69f772d8
266	45fa89b7-ed47-4c23-924f-b690b42ce455	listo	entregado	2026-12-10 01:48:53.389133-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
267	121df8c6-338c-4ac3-ba11-9f106f96af8a	listo	entregado	2026-12-10 02:00:41.747815-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
268	d0a493ee-d6d5-48ab-b322-7846eb354798	listo	entregado	2026-12-10 02:00:42.278773-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
269	c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	\N	nuevo	2026-12-10 21:48:35.328968-03	3e48deac-9672-4089-8718-47eedb8b61fb
270	c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	nuevo	preparando	2026-12-10 21:48:57.482898-03	dfd21166-4e71-4f61-9129-395e69f772d8
271	c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	preparando	listo	2026-12-10 21:52:31.314637-03	dfd21166-4e71-4f61-9129-395e69f772d8
272	8540a30d-7344-44de-b8da-d1b3703c697a	\N	nuevo	2026-12-10 21:57:24.520446-03	3e48deac-9672-4089-8718-47eedb8b61fb
273	8540a30d-7344-44de-b8da-d1b3703c697a	nuevo	preparando	2026-12-10 21:59:02.279386-03	dfd21166-4e71-4f61-9129-395e69f772d8
274	8540a30d-7344-44de-b8da-d1b3703c697a	preparando	listo	2026-12-10 22:07:59.27969-03	dfd21166-4e71-4f61-9129-395e69f772d8
275	c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	listo	entregado	2026-12-10 22:10:12.669082-03	3e48deac-9672-4089-8718-47eedb8b61fb
276	8540a30d-7344-44de-b8da-d1b3703c697a	listo	entregado	2026-12-10 22:15:46.736692-03	3e48deac-9672-4089-8718-47eedb8b61fb
277	01e17738-4812-4b47-8850-a0d3a1763424	\N	nuevo	2026-12-10 23:12:57.411282-03	3e48deac-9672-4089-8718-47eedb8b61fb
278	01e17738-4812-4b47-8850-a0d3a1763424	nuevo	preparando	2026-12-10 23:14:12.013113-03	dfd21166-4e71-4f61-9129-395e69f772d8
279	01e17738-4812-4b47-8850-a0d3a1763424	preparando	listo	2026-12-10 23:14:12.888061-03	dfd21166-4e71-4f61-9129-395e69f772d8
280	01e17738-4812-4b47-8850-a0d3a1763424	listo	entregado	2026-12-10 23:17:34.216652-03	3e48deac-9672-4089-8718-47eedb8b61fb
281	15e8da6b-a952-4179-8bb1-1077b208d78a	\N	nuevo	2026-12-10 23:48:34.212456-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
282	15e8da6b-a952-4179-8bb1-1077b208d78a	nuevo	cancelado	2026-12-10 23:50:06.720475-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
283	8a6cddd4-5f0b-4e30-9fd3-2f074598184d	\N	nuevo	2026-12-10 23:50:14.620124-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
284	8a6cddd4-5f0b-4e30-9fd3-2f074598184d	nuevo	preparando	2026-12-10 23:50:15.746102-03	dfd21166-4e71-4f61-9129-395e69f772d8
285	8a6cddd4-5f0b-4e30-9fd3-2f074598184d	preparando	listo	2026-12-10 23:50:16.60641-03	dfd21166-4e71-4f61-9129-395e69f772d8
286	8a6cddd4-5f0b-4e30-9fd3-2f074598184d	listo	entregado	2026-12-11 00:00:05.282126-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
287	76521f71-7360-4560-a77e-dd8494d397b7	\N	nuevo	2026-12-11 00:21:31.910081-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
288	76521f71-7360-4560-a77e-dd8494d397b7	nuevo	preparando	2026-12-11 00:22:06.335107-03	dfd21166-4e71-4f61-9129-395e69f772d8
289	76521f71-7360-4560-a77e-dd8494d397b7	preparando	listo	2026-12-11 00:22:09.470969-03	dfd21166-4e71-4f61-9129-395e69f772d8
290	e4495f64-59d2-48ff-aa66-cb268c1c7e02	\N	nuevo	2026-12-11 00:39:52.731551-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
291	76521f71-7360-4560-a77e-dd8494d397b7	listo	entregado	2026-12-11 00:44:17.166947-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
292	e4495f64-59d2-48ff-aa66-cb268c1c7e02	nuevo	preparando	2026-12-11 00:46:16.69298-03	dfd21166-4e71-4f61-9129-395e69f772d8
293	e4495f64-59d2-48ff-aa66-cb268c1c7e02	preparando	listo	2026-12-11 00:46:20.94243-03	dfd21166-4e71-4f61-9129-395e69f772d8
294	e4495f64-59d2-48ff-aa66-cb268c1c7e02	listo	entregado	2026-12-11 00:55:08.357832-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
295	9748f6e3-c96d-467c-92b5-7e8051c5d7f0	\N	nuevo	2026-12-11 21:41:04.5233-03	3e48deac-9672-4089-8718-47eedb8b61fb
296	9748f6e3-c96d-467c-92b5-7e8051c5d7f0	nuevo	preparando	2026-12-11 21:41:56.940086-03	dfd21166-4e71-4f61-9129-395e69f772d8
297	9748f6e3-c96d-467c-92b5-7e8051c5d7f0	preparando	listo	2026-12-11 21:41:57.812184-03	dfd21166-4e71-4f61-9129-395e69f772d8
298	9748f6e3-c96d-467c-92b5-7e8051c5d7f0	listo	entregado	2026-12-11 21:48:22.244044-03	3e48deac-9672-4089-8718-47eedb8b61fb
299	e09010d3-f836-404e-8021-95b2b01c045c	\N	entregado	2026-12-11 22:13:15.385177-03	3e48deac-9672-4089-8718-47eedb8b61fb
300	e5061624-69b4-4ca7-bf4e-ac97e55c6ad1	\N	nuevo	2026-12-11 23:07:06.393833-03	3e48deac-9672-4089-8718-47eedb8b61fb
301	e5061624-69b4-4ca7-bf4e-ac97e55c6ad1	nuevo	preparando	2026-12-11 23:07:24.438359-03	dfd21166-4e71-4f61-9129-395e69f772d8
302	e5061624-69b4-4ca7-bf4e-ac97e55c6ad1	preparando	cancelado	2026-12-11 23:07:55.378065-03	3e48deac-9672-4089-8718-47eedb8b61fb
303	bd4fff78-4fa4-46e3-b372-f94e650b743d	\N	nuevo	2026-12-11 23:08:30.818754-03	3e48deac-9672-4089-8718-47eedb8b61fb
304	bd4fff78-4fa4-46e3-b372-f94e650b743d	nuevo	preparando	2026-12-11 23:08:35.965336-03	dfd21166-4e71-4f61-9129-395e69f772d8
305	1ac6e6eb-9d7f-4e60-9b3e-4d1988e0dd98	\N	nuevo	2026-12-11 23:09:31.097705-03	3e48deac-9672-4089-8718-47eedb8b61fb
306	1ac6e6eb-9d7f-4e60-9b3e-4d1988e0dd98	nuevo	preparando	2026-12-11 23:09:35.008098-03	dfd21166-4e71-4f61-9129-395e69f772d8
307	1ac6e6eb-9d7f-4e60-9b3e-4d1988e0dd98	preparando	listo	2026-12-11 23:18:01.729539-03	dfd21166-4e71-4f61-9129-395e69f772d8
308	bd4fff78-4fa4-46e3-b372-f94e650b743d	preparando	listo	2026-12-11 23:18:04.980859-03	dfd21166-4e71-4f61-9129-395e69f772d8
309	1ac6e6eb-9d7f-4e60-9b3e-4d1988e0dd98	listo	entregado	2026-12-11 23:27:54.740922-03	3e48deac-9672-4089-8718-47eedb8b61fb
310	bd4fff78-4fa4-46e3-b372-f94e650b743d	listo	entregado	2026-12-11 23:27:55.771073-03	3e48deac-9672-4089-8718-47eedb8b61fb
311	35c8e056-1d46-47dd-9856-c92dc93fe84d	\N	nuevo	2026-12-12 21:35:31.605863-03	3e48deac-9672-4089-8718-47eedb8b61fb
312	35c8e056-1d46-47dd-9856-c92dc93fe84d	nuevo	preparando	2026-12-12 21:35:42.957853-03	dfd21166-4e71-4f61-9129-395e69f772d8
313	dfd1db6d-9eff-4f70-8e91-743a27493d9e	\N	listo	2026-12-12 21:39:29.348234-03	3e48deac-9672-4089-8718-47eedb8b61fb
314	35c8e056-1d46-47dd-9856-c92dc93fe84d	preparando	listo	2026-12-12 21:45:10.100165-03	dfd21166-4e71-4f61-9129-395e69f772d8
315	74559d8f-5bea-448b-955e-f7a365f3635c	\N	nuevo	2026-12-12 22:01:10.757238-03	3e48deac-9672-4089-8718-47eedb8b61fb
316	74559d8f-5bea-448b-955e-f7a365f3635c	nuevo	preparando	2026-12-12 22:02:11.982118-03	dfd21166-4e71-4f61-9129-395e69f772d8
317	35c8e056-1d46-47dd-9856-c92dc93fe84d	listo	entregado	2026-12-12 22:02:25.026088-03	3e48deac-9672-4089-8718-47eedb8b61fb
318	dfd1db6d-9eff-4f70-8e91-743a27493d9e	listo	entregado	2026-12-12 22:02:26.202161-03	3e48deac-9672-4089-8718-47eedb8b61fb
319	74559d8f-5bea-448b-955e-f7a365f3635c	preparando	listo	2026-12-12 22:10:33.492112-03	dfd21166-4e71-4f61-9129-395e69f772d8
320	eb3e4fb8-b2af-4a22-ae4b-782849b379e1	\N	nuevo	2026-12-12 22:11:18.456645-03	3e48deac-9672-4089-8718-47eedb8b61fb
321	eb3e4fb8-b2af-4a22-ae4b-782849b379e1	nuevo	preparando	2026-12-12 22:11:35.802858-03	dfd21166-4e71-4f61-9129-395e69f772d8
322	eb3e4fb8-b2af-4a22-ae4b-782849b379e1	preparando	listo	2026-12-12 22:21:24.375307-03	dfd21166-4e71-4f61-9129-395e69f772d8
323	74559d8f-5bea-448b-955e-f7a365f3635c	listo	entregado	2026-12-12 22:25:23.073879-03	3e48deac-9672-4089-8718-47eedb8b61fb
324	eb3e4fb8-b2af-4a22-ae4b-782849b379e1	listo	entregado	2026-12-12 22:32:45.551994-03	3e48deac-9672-4089-8718-47eedb8b61fb
325	bccd9e8e-0607-444e-be63-914cc665d551	\N	nuevo	2026-12-12 22:37:35.764229-03	3e48deac-9672-4089-8718-47eedb8b61fb
326	bccd9e8e-0607-444e-be63-914cc665d551	nuevo	preparando	2026-12-12 22:37:54.031806-03	dfd21166-4e71-4f61-9129-395e69f772d8
327	e477cb5f-6220-4a8f-bb7f-fab47c7301da	\N	nuevo	2026-12-12 22:44:18.949001-03	3e48deac-9672-4089-8718-47eedb8b61fb
328	e477cb5f-6220-4a8f-bb7f-fab47c7301da	nuevo	preparando	2026-12-12 22:48:24.970033-03	dfd21166-4e71-4f61-9129-395e69f772d8
329	bccd9e8e-0607-444e-be63-914cc665d551	preparando	listo	2026-12-12 22:53:21.957199-03	dfd21166-4e71-4f61-9129-395e69f772d8
330	e477cb5f-6220-4a8f-bb7f-fab47c7301da	preparando	listo	2026-12-12 22:53:23.712999-03	dfd21166-4e71-4f61-9129-395e69f772d8
331	bccd9e8e-0607-444e-be63-914cc665d551	listo	entregado	2026-12-12 23:00:25.123506-03	3e48deac-9672-4089-8718-47eedb8b61fb
332	e477cb5f-6220-4a8f-bb7f-fab47c7301da	listo	entregado	2026-12-12 23:00:31.230339-03	3e48deac-9672-4089-8718-47eedb8b61fb
333	06f4b7fc-a937-48a3-8e17-9854d92fac0b	\N	entregado	2026-12-12 23:29:15.99149-03	3e48deac-9672-4089-8718-47eedb8b61fb
334	631b673c-532d-4c05-af20-2fd8b0522ed2	\N	nuevo	2026-12-13 20:38:50.718575-03	3e48deac-9672-4089-8718-47eedb8b61fb
335	631b673c-532d-4c05-af20-2fd8b0522ed2	nuevo	preparando	2026-12-13 20:39:12.446314-03	dfd21166-4e71-4f61-9129-395e69f772d8
336	631b673c-532d-4c05-af20-2fd8b0522ed2	preparando	listo	2026-12-13 20:45:41.749551-03	dfd21166-4e71-4f61-9129-395e69f772d8
337	631b673c-532d-4c05-af20-2fd8b0522ed2	listo	entregado	2026-12-13 21:02:02.665028-03	3e48deac-9672-4089-8718-47eedb8b61fb
338	32855c04-4111-45ae-b349-8b03fd8d69b3	\N	nuevo	2026-12-13 21:11:17.297624-03	3e48deac-9672-4089-8718-47eedb8b61fb
339	32855c04-4111-45ae-b349-8b03fd8d69b3	nuevo	preparando	2026-12-13 21:11:44.187469-03	dfd21166-4e71-4f61-9129-395e69f772d8
340	32855c04-4111-45ae-b349-8b03fd8d69b3	preparando	listo	2026-12-13 21:30:46.223044-03	dfd21166-4e71-4f61-9129-395e69f772d8
341	53c85d68-e74d-4cd2-aeb7-31bc8c8103b6	\N	nuevo	2026-12-13 21:42:22.348271-03	3e48deac-9672-4089-8718-47eedb8b61fb
342	53c85d68-e74d-4cd2-aeb7-31bc8c8103b6	nuevo	preparando	2026-12-13 21:42:25.783371-03	dfd21166-4e71-4f61-9129-395e69f772d8
343	53c85d68-e74d-4cd2-aeb7-31bc8c8103b6	preparando	listo	2026-12-13 21:45:40.943668-03	dfd21166-4e71-4f61-9129-395e69f772d8
344	32855c04-4111-45ae-b349-8b03fd8d69b3	listo	entregado	2026-12-13 22:08:55.229655-03	3e48deac-9672-4089-8718-47eedb8b61fb
345	0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	\N	nuevo	2026-12-13 22:28:24.506991-03	3e48deac-9672-4089-8718-47eedb8b61fb
346	0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	nuevo	preparando	2026-12-13 22:29:33.568374-03	dfd21166-4e71-4f61-9129-395e69f772d8
347	0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	preparando	listo	2026-12-13 22:40:35.739482-03	dfd21166-4e71-4f61-9129-395e69f772d8
348	a8125829-6595-4eb9-b6a9-26d3739aa247	\N	entregado	2026-12-13 22:43:49.043741-03	3e48deac-9672-4089-8718-47eedb8b61fb
349	53c85d68-e74d-4cd2-aeb7-31bc8c8103b6	listo	entregado	2026-12-13 22:43:53.117332-03	3e48deac-9672-4089-8718-47eedb8b61fb
350	84d52609-3f10-4757-b186-310fc5275a58	\N	entregado	2026-12-13 22:48:38.697022-03	3e48deac-9672-4089-8718-47eedb8b61fb
351	0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	listo	entregado	2026-12-13 22:49:03.681497-03	3e48deac-9672-4089-8718-47eedb8b61fb
352	7895f1f3-21a8-4677-b1b2-cb97c8d3ed9d	\N	nuevo	2026-12-13 22:57:25.616235-03	3e48deac-9672-4089-8718-47eedb8b61fb
353	7895f1f3-21a8-4677-b1b2-cb97c8d3ed9d	nuevo	preparando	2026-12-13 22:58:20.378435-03	dfd21166-4e71-4f61-9129-395e69f772d8
354	7895f1f3-21a8-4677-b1b2-cb97c8d3ed9d	preparando	listo	2026-12-13 23:11:56.608331-03	dfd21166-4e71-4f61-9129-395e69f772d8
355	7895f1f3-21a8-4677-b1b2-cb97c8d3ed9d	listo	cancelado	2026-12-13 23:13:30.345533-03	3e48deac-9672-4089-8718-47eedb8b61fb
356	a065fa4d-631f-4a06-9b34-6c503b48a73b	\N	nuevo	2026-12-13 23:13:45.412254-03	3e48deac-9672-4089-8718-47eedb8b61fb
357	a065fa4d-631f-4a06-9b34-6c503b48a73b	nuevo	listo	2026-12-13 23:13:49.397906-03	3e48deac-9672-4089-8718-47eedb8b61fb
358	a065fa4d-631f-4a06-9b34-6c503b48a73b	listo	entregado	2026-12-13 23:13:51.906832-03	3e48deac-9672-4089-8718-47eedb8b61fb
359	6251fe5c-3a42-4afe-a6df-dcbd0942eaf7	\N	entregado	2026-12-14 20:08:31.883746-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
360	a61a5c2d-8c53-4c9f-a813-e6d5a1ff9680	\N	nuevo	2026-12-14 20:08:43.979662-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
361	a61a5c2d-8c53-4c9f-a813-e6d5a1ff9680	nuevo	listo	2026-12-14 20:08:51.404795-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
362	a61a5c2d-8c53-4c9f-a813-e6d5a1ff9680	listo	entregado	2026-12-14 20:08:53.889148-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
363	984f6385-c6d0-4b92-8c9e-b7ba62f01845	\N	entregado	2026-12-15 20:16:36.262986-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
364	c8fa324e-7578-4c25-a6bd-468dc872e9a6	\N	nuevo	2026-12-15 20:18:47.847969-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
365	c8fa324e-7578-4c25-a6bd-468dc872e9a6	nuevo	preparando	2026-12-15 20:21:24.387316-03	dfd21166-4e71-4f61-9129-395e69f772d8
366	c8fa324e-7578-4c25-a6bd-468dc872e9a6	preparando	listo	2026-12-15 20:25:02.018746-03	dfd21166-4e71-4f61-9129-395e69f772d8
367	c8fa324e-7578-4c25-a6bd-468dc872e9a6	listo	entregado	2026-12-15 21:30:19.078867-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
368	9e42edb6-1332-4613-aad3-a37fd9e11a01	\N	nuevo	2026-12-15 22:11:06.282154-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
369	9e42edb6-1332-4613-aad3-a37fd9e11a01	nuevo	preparando	2026-12-15 22:11:42.659446-03	dfd21166-4e71-4f61-9129-395e69f772d8
370	9e42edb6-1332-4613-aad3-a37fd9e11a01	preparando	listo	2026-12-15 22:14:59.784007-03	dfd21166-4e71-4f61-9129-395e69f772d8
371	4fad658a-d053-4f79-b3aa-e69674008c67	\N	nuevo	2026-12-15 22:22:14.117182-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
372	4fad658a-d053-4f79-b3aa-e69674008c67	nuevo	preparando	2026-12-15 22:23:18.286591-03	dfd21166-4e71-4f61-9129-395e69f772d8
373	29012bd6-5a86-4b76-a19c-5e8c257fc5cf	\N	nuevo	2026-12-15 22:29:39.690829-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
374	4fad658a-d053-4f79-b3aa-e69674008c67	preparando	listo	2026-12-15 22:45:35.817639-03	dfd21166-4e71-4f61-9129-395e69f772d8
375	29012bd6-5a86-4b76-a19c-5e8c257fc5cf	nuevo	preparando	2026-12-15 22:45:36.332976-03	dfd21166-4e71-4f61-9129-395e69f772d8
376	29012bd6-5a86-4b76-a19c-5e8c257fc5cf	preparando	listo	2026-12-15 22:45:37.015925-03	dfd21166-4e71-4f61-9129-395e69f772d8
377	4fad658a-d053-4f79-b3aa-e69674008c67	listo	entregado	2026-12-15 22:45:41.571532-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
378	29012bd6-5a86-4b76-a19c-5e8c257fc5cf	listo	entregado	2026-12-15 23:08:16.657813-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
379	9e42edb6-1332-4613-aad3-a37fd9e11a01	listo	entregado	2026-12-15 23:24:28.180715-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
380	b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	\N	nuevo	2026-12-15 23:24:29.930027-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
381	b60880ca-6408-4bf7-bd39-1f6ba6d07fe2	\N	entregado	2026-12-15 23:25:05.926957-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
382	b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	nuevo	preparando	2026-12-15 23:26:32.838532-03	dfd21166-4e71-4f61-9129-395e69f772d8
383	b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	preparando	listo	2026-12-15 23:26:33.749587-03	dfd21166-4e71-4f61-9129-395e69f772d8
384	b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	listo	entregado	2026-12-16 00:03:49.853072-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
385	ff973a9f-9e5c-4526-83da-5eff7bd94efd	\N	nuevo	2026-12-16 00:03:55.305635-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
386	ff973a9f-9e5c-4526-83da-5eff7bd94efd	nuevo	preparando	2026-12-16 00:15:59.596105-03	dfd21166-4e71-4f61-9129-395e69f772d8
387	ff973a9f-9e5c-4526-83da-5eff7bd94efd	preparando	listo	2026-12-16 00:16:44.354337-03	dfd21166-4e71-4f61-9129-395e69f772d8
388	ff973a9f-9e5c-4526-83da-5eff7bd94efd	listo	entregado	2026-12-16 00:17:35.871381-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
389	6826efce-30da-40ad-97dd-104e75152c1e	\N	nuevo	2026-12-16 20:34:36.413419-03	3e48deac-9672-4089-8718-47eedb8b61fb
390	6826efce-30da-40ad-97dd-104e75152c1e	nuevo	preparando	2026-12-16 20:36:15.290629-03	dfd21166-4e71-4f61-9129-395e69f772d8
391	d5fd97f9-bfb9-47bd-8592-06da415d40a7	\N	nuevo	2026-12-16 20:38:17.904352-03	3e48deac-9672-4089-8718-47eedb8b61fb
392	d5fd97f9-bfb9-47bd-8592-06da415d40a7	nuevo	preparando	2026-12-16 20:38:39.172772-03	dfd21166-4e71-4f61-9129-395e69f772d8
393	0d25f596-33e1-4f9a-a64b-70c18f8a642f	\N	nuevo	2026-12-16 20:39:29.122676-03	3e48deac-9672-4089-8718-47eedb8b61fb
394	0d25f596-33e1-4f9a-a64b-70c18f8a642f	nuevo	preparando	2026-12-16 20:40:19.921125-03	dfd21166-4e71-4f61-9129-395e69f772d8
395	6826efce-30da-40ad-97dd-104e75152c1e	preparando	listo	2026-12-16 20:56:35.861085-03	dfd21166-4e71-4f61-9129-395e69f772d8
396	d5fd97f9-bfb9-47bd-8592-06da415d40a7	preparando	listo	2026-12-16 20:56:36.76376-03	dfd21166-4e71-4f61-9129-395e69f772d8
397	0d25f596-33e1-4f9a-a64b-70c18f8a642f	preparando	listo	2026-12-16 20:56:37.528661-03	dfd21166-4e71-4f61-9129-395e69f772d8
398	6826efce-30da-40ad-97dd-104e75152c1e	listo	entregado	2026-12-16 21:03:17.883851-03	3e48deac-9672-4089-8718-47eedb8b61fb
399	d5fd97f9-bfb9-47bd-8592-06da415d40a7	listo	entregado	2026-12-16 21:03:18.553035-03	3e48deac-9672-4089-8718-47eedb8b61fb
400	0d25f596-33e1-4f9a-a64b-70c18f8a642f	listo	entregado	2026-12-16 21:03:19.040713-03	3e48deac-9672-4089-8718-47eedb8b61fb
401	72045ccd-4e77-44be-bc37-4b4eb0115143	\N	nuevo	2026-12-16 21:03:44.489788-03	3e48deac-9672-4089-8718-47eedb8b61fb
402	72045ccd-4e77-44be-bc37-4b4eb0115143	nuevo	preparando	2026-12-16 21:05:58.642461-03	dfd21166-4e71-4f61-9129-395e69f772d8
403	72045ccd-4e77-44be-bc37-4b4eb0115143	preparando	listo	2026-12-16 21:13:01.805071-03	dfd21166-4e71-4f61-9129-395e69f772d8
404	72045ccd-4e77-44be-bc37-4b4eb0115143	listo	entregado	2026-12-16 21:43:28.964031-03	3e48deac-9672-4089-8718-47eedb8b61fb
405	b29b450c-9f8f-4229-add3-974058ff208f	\N	nuevo	2026-12-16 22:08:39.992026-03	3e48deac-9672-4089-8718-47eedb8b61fb
406	b29b450c-9f8f-4229-add3-974058ff208f	nuevo	preparando	2026-12-16 22:08:46.230671-03	dfd21166-4e71-4f61-9129-395e69f772d8
407	2135df51-18e6-4499-8427-3dfcf64c0a1e	\N	nuevo	2026-12-16 22:09:48.990667-03	3e48deac-9672-4089-8718-47eedb8b61fb
408	2135df51-18e6-4499-8427-3dfcf64c0a1e	nuevo	preparando	2026-12-16 22:10:06.833973-03	dfd21166-4e71-4f61-9129-395e69f772d8
409	43f82a76-37c7-43ce-a7d3-2b2e9a6b3cce	\N	nuevo	2026-12-16 22:12:30.081034-03	3e48deac-9672-4089-8718-47eedb8b61fb
410	43f82a76-37c7-43ce-a7d3-2b2e9a6b3cce	nuevo	preparando	2026-12-16 22:12:56.327424-03	dfd21166-4e71-4f61-9129-395e69f772d8
411	b29b450c-9f8f-4229-add3-974058ff208f	preparando	listo	2026-12-16 22:28:52.795205-03	dfd21166-4e71-4f61-9129-395e69f772d8
412	43f82a76-37c7-43ce-a7d3-2b2e9a6b3cce	preparando	listo	2026-12-16 22:28:53.177063-03	dfd21166-4e71-4f61-9129-395e69f772d8
413	2135df51-18e6-4499-8427-3dfcf64c0a1e	preparando	listo	2026-12-16 22:28:54.008178-03	dfd21166-4e71-4f61-9129-395e69f772d8
414	b29b450c-9f8f-4229-add3-974058ff208f	listo	entregado	2026-12-16 22:39:27.429263-03	3e48deac-9672-4089-8718-47eedb8b61fb
415	2135df51-18e6-4499-8427-3dfcf64c0a1e	listo	entregado	2026-12-16 22:48:19.284502-03	3e48deac-9672-4089-8718-47eedb8b61fb
416	43f82a76-37c7-43ce-a7d3-2b2e9a6b3cce	listo	entregado	2026-12-16 22:48:27.876977-03	3e48deac-9672-4089-8718-47eedb8b61fb
417	e237e7c4-eb0e-4b87-88ee-1cbd0879d4a7	\N	nuevo	2026-12-16 23:46:02.136043-03	3e48deac-9672-4089-8718-47eedb8b61fb
418	e237e7c4-eb0e-4b87-88ee-1cbd0879d4a7	nuevo	preparando	2026-12-16 23:47:36.785745-03	dfd21166-4e71-4f61-9129-395e69f772d8
419	e237e7c4-eb0e-4b87-88ee-1cbd0879d4a7	preparando	listo	2026-12-16 23:47:38.278191-03	dfd21166-4e71-4f61-9129-395e69f772d8
420	e237e7c4-eb0e-4b87-88ee-1cbd0879d4a7	listo	entregado	2026-12-16 23:48:00.108426-03	3e48deac-9672-4089-8718-47eedb8b61fb
421	34c58b32-b96a-466b-8ffa-85d65784d2c1	\N	nuevo	2026-12-17 22:06:13.596561-03	3e48deac-9672-4089-8718-47eedb8b61fb
422	34c58b32-b96a-466b-8ffa-85d65784d2c1	nuevo	preparando	2026-12-17 22:06:51.820071-03	dfd21166-4e71-4f61-9129-395e69f772d8
423	4077ea6e-0804-4f2a-bdfd-5f578684c073	\N	nuevo	2026-12-17 22:08:04.468993-03	3e48deac-9672-4089-8718-47eedb8b61fb
424	4077ea6e-0804-4f2a-bdfd-5f578684c073	nuevo	preparando	2026-12-17 22:08:13.709484-03	dfd21166-4e71-4f61-9129-395e69f772d8
425	0b08c158-3bdc-432d-9c27-3e92d7854e4f	\N	nuevo	2026-12-17 22:18:04.225237-03	3e48deac-9672-4089-8718-47eedb8b61fb
426	0b08c158-3bdc-432d-9c27-3e92d7854e4f	nuevo	preparando	2026-12-17 22:19:28.55422-03	dfd21166-4e71-4f61-9129-395e69f772d8
427	34c58b32-b96a-466b-8ffa-85d65784d2c1	preparando	listo	2026-12-17 22:19:30.284873-03	dfd21166-4e71-4f61-9129-395e69f772d8
428	4077ea6e-0804-4f2a-bdfd-5f578684c073	preparando	listo	2026-12-17 22:19:31.385396-03	dfd21166-4e71-4f61-9129-395e69f772d8
429	7014df08-f643-4ae7-8c83-ec461936ae69	\N	nuevo	2026-12-17 22:23:45.050148-03	3e48deac-9672-4089-8718-47eedb8b61fb
430	7014df08-f643-4ae7-8c83-ec461936ae69	nuevo	preparando	2026-12-17 22:26:20.237193-03	dfd21166-4e71-4f61-9129-395e69f772d8
431	0b08c158-3bdc-432d-9c27-3e92d7854e4f	preparando	listo	2026-12-17 22:26:21.305001-03	dfd21166-4e71-4f61-9129-395e69f772d8
432	7014df08-f643-4ae7-8c83-ec461936ae69	preparando	listo	2026-12-17 22:33:16.211198-03	dfd21166-4e71-4f61-9129-395e69f772d8
433	34c58b32-b96a-466b-8ffa-85d65784d2c1	listo	entregado	2026-12-17 22:48:21.812805-03	3e48deac-9672-4089-8718-47eedb8b61fb
434	4077ea6e-0804-4f2a-bdfd-5f578684c073	listo	entregado	2026-12-17 22:48:23.013792-03	3e48deac-9672-4089-8718-47eedb8b61fb
435	0b08c158-3bdc-432d-9c27-3e92d7854e4f	listo	entregado	2026-12-17 22:48:25.109714-03	3e48deac-9672-4089-8718-47eedb8b61fb
436	ff5c0ade-fdb6-4ba2-b35f-a9ee52c7ce98	\N	nuevo	2026-12-17 23:42:13.385675-03	3e48deac-9672-4089-8718-47eedb8b61fb
437	7014df08-f643-4ae7-8c83-ec461936ae69	listo	entregado	2026-12-17 23:42:19.605224-03	3e48deac-9672-4089-8718-47eedb8b61fb
438	ff5c0ade-fdb6-4ba2-b35f-a9ee52c7ce98	nuevo	preparando	2026-12-17 23:42:27.841323-03	dfd21166-4e71-4f61-9129-395e69f772d8
439	ff5c0ade-fdb6-4ba2-b35f-a9ee52c7ce98	preparando	listo	2026-12-17 23:47:41.557608-03	dfd21166-4e71-4f61-9129-395e69f772d8
440	ff5c0ade-fdb6-4ba2-b35f-a9ee52c7ce98	listo	entregado	2026-12-18 00:03:01.09364-03	3e48deac-9672-4089-8718-47eedb8b61fb
441	d8f974eb-03b6-473c-a9e3-55cb3293577f	\N	nuevo	2026-12-18 21:06:16.458198-03	3e48deac-9672-4089-8718-47eedb8b61fb
442	d8f974eb-03b6-473c-a9e3-55cb3293577f	nuevo	listo	2026-12-18 21:06:19.327583-03	3e48deac-9672-4089-8718-47eedb8b61fb
443	d8f974eb-03b6-473c-a9e3-55cb3293577f	listo	entregado	2026-12-18 21:06:20.238087-03	3e48deac-9672-4089-8718-47eedb8b61fb
444	29289eca-0f95-4ce5-b9f7-d67b4bcccd8c	\N	nuevo	2026-12-18 21:38:38.583061-03	3e48deac-9672-4089-8718-47eedb8b61fb
445	29289eca-0f95-4ce5-b9f7-d67b4bcccd8c	nuevo	preparando	2026-12-18 21:38:43.837451-03	dfd21166-4e71-4f61-9129-395e69f772d8
446	74f899d7-ed10-450e-a459-352324fa8c33	\N	nuevo	2026-12-18 21:41:26.529401-03	3e48deac-9672-4089-8718-47eedb8b61fb
447	74f899d7-ed10-450e-a459-352324fa8c33	nuevo	preparando	2026-12-18 21:41:34.540159-03	dfd21166-4e71-4f61-9129-395e69f772d8
448	29289eca-0f95-4ce5-b9f7-d67b4bcccd8c	preparando	listo	2026-12-18 21:48:15.181988-03	dfd21166-4e71-4f61-9129-395e69f772d8
449	17a03d6f-dea4-4afc-9bcc-efab8cc5ff8e	\N	nuevo	2026-12-18 21:50:40.092026-03	3e48deac-9672-4089-8718-47eedb8b61fb
450	74f899d7-ed10-450e-a459-352324fa8c33	preparando	listo	2026-12-18 21:51:36.227662-03	dfd21166-4e71-4f61-9129-395e69f772d8
451	17a03d6f-dea4-4afc-9bcc-efab8cc5ff8e	nuevo	preparando	2026-12-18 21:54:44.463591-03	dfd21166-4e71-4f61-9129-395e69f772d8
452	a1de9e0f-6ec0-4d07-a671-167ee1b46099	\N	nuevo	2026-12-18 21:55:39.232004-03	3e48deac-9672-4089-8718-47eedb8b61fb
453	a1de9e0f-6ec0-4d07-a671-167ee1b46099	nuevo	preparando	2026-12-18 21:58:26.305449-03	dfd21166-4e71-4f61-9129-395e69f772d8
454	b8d72463-c0a6-4c71-a27b-1218a2336174	\N	nuevo	2026-12-18 22:01:23.373577-03	3e48deac-9672-4089-8718-47eedb8b61fb
455	b8d72463-c0a6-4c71-a27b-1218a2336174	nuevo	preparando	2026-12-18 22:02:22.384468-03	dfd21166-4e71-4f61-9129-395e69f772d8
456	29289eca-0f95-4ce5-b9f7-d67b4bcccd8c	listo	entregado	2026-12-18 22:03:33.180751-03	3e48deac-9672-4089-8718-47eedb8b61fb
457	74f899d7-ed10-450e-a459-352324fa8c33	listo	entregado	2026-12-18 22:03:37.457605-03	3e48deac-9672-4089-8718-47eedb8b61fb
458	1494273c-e721-4b77-94de-bf96739572bd	\N	nuevo	2026-12-18 22:12:13.394244-03	3e48deac-9672-4089-8718-47eedb8b61fb
459	17a03d6f-dea4-4afc-9bcc-efab8cc5ff8e	preparando	listo	2026-12-18 22:17:10.3527-03	dfd21166-4e71-4f61-9129-395e69f772d8
460	17a03d6f-dea4-4afc-9bcc-efab8cc5ff8e	listo	entregado	2026-12-18 22:19:04.353083-03	3e48deac-9672-4089-8718-47eedb8b61fb
461	a1de9e0f-6ec0-4d07-a671-167ee1b46099	preparando	listo	2026-12-18 22:22:38.645262-03	dfd21166-4e71-4f61-9129-395e69f772d8
462	b8d72463-c0a6-4c71-a27b-1218a2336174	preparando	listo	2026-12-18 22:23:20.738805-03	dfd21166-4e71-4f61-9129-395e69f772d8
463	1494273c-e721-4b77-94de-bf96739572bd	nuevo	preparando	2026-12-18 22:28:31.597655-03	dfd21166-4e71-4f61-9129-395e69f772d8
464	1494273c-e721-4b77-94de-bf96739572bd	preparando	listo	2026-12-18 22:28:33.632844-03	dfd21166-4e71-4f61-9129-395e69f772d8
465	a1de9e0f-6ec0-4d07-a671-167ee1b46099	listo	entregado	2026-12-18 22:59:51.966424-03	3e48deac-9672-4089-8718-47eedb8b61fb
466	b8d72463-c0a6-4c71-a27b-1218a2336174	listo	entregado	2026-12-18 22:59:52.737144-03	3e48deac-9672-4089-8718-47eedb8b61fb
467	1494273c-e721-4b77-94de-bf96739572bd	listo	entregado	2026-12-18 22:59:56.30599-03	3e48deac-9672-4089-8718-47eedb8b61fb
468	9a6b1f89-10da-4d38-ad5a-5fd844646cd1	\N	nuevo	2026-12-19 00:35:42.971248-03	3e48deac-9672-4089-8718-47eedb8b61fb
469	9a6b1f89-10da-4d38-ad5a-5fd844646cd1	nuevo	listo	2026-12-19 00:35:45.290942-03	3e48deac-9672-4089-8718-47eedb8b61fb
470	9a6b1f89-10da-4d38-ad5a-5fd844646cd1	listo	entregado	2026-12-19 00:35:46.474154-03	3e48deac-9672-4089-8718-47eedb8b61fb
471	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	\N	nuevo	2026-12-19 21:22:23.533528-03	3e48deac-9672-4089-8718-47eedb8b61fb
472	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	nuevo	preparando	2026-12-19 21:23:19.256675-03	dfd21166-4e71-4f61-9129-395e69f772d8
473	fd2e45e1-8c1c-4c4b-a7c5-bae28f034acc	\N	nuevo	2026-12-19 21:25:08.360795-03	3e48deac-9672-4089-8718-47eedb8b61fb
474	fd2e45e1-8c1c-4c4b-a7c5-bae28f034acc	nuevo	preparando	2026-12-19 21:26:16.743295-03	dfd21166-4e71-4f61-9129-395e69f772d8
475	44169c15-1246-4da5-aeb9-2d02d999ca8a	\N	nuevo	2026-12-19 21:32:48.166376-03	3e48deac-9672-4089-8718-47eedb8b61fb
476	44169c15-1246-4da5-aeb9-2d02d999ca8a	nuevo	preparando	2026-12-19 21:35:46.719061-03	dfd21166-4e71-4f61-9129-395e69f772d8
477	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	preparando	listo	2026-12-19 21:45:58.784898-03	dfd21166-4e71-4f61-9129-395e69f772d8
478	44169c15-1246-4da5-aeb9-2d02d999ca8a	preparando	listo	2026-12-19 21:45:59.411461-03	dfd21166-4e71-4f61-9129-395e69f772d8
479	fd2e45e1-8c1c-4c4b-a7c5-bae28f034acc	preparando	listo	2026-12-19 21:46:00.254159-03	dfd21166-4e71-4f61-9129-395e69f772d8
480	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	listo	entregado	2026-12-19 21:50:40.382055-03	3e48deac-9672-4089-8718-47eedb8b61fb
481	fd2e45e1-8c1c-4c4b-a7c5-bae28f034acc	listo	entregado	2026-12-19 21:50:41.40259-03	3e48deac-9672-4089-8718-47eedb8b61fb
482	44169c15-1246-4da5-aeb9-2d02d999ca8a	listo	entregado	2026-12-19 21:58:32.33264-03	3e48deac-9672-4089-8718-47eedb8b61fb
483	06f5b063-5e60-4752-b75a-b487c3a2f48a	\N	nuevo	2026-12-19 23:00:38.343427-03	3e48deac-9672-4089-8718-47eedb8b61fb
484	06f5b063-5e60-4752-b75a-b487c3a2f48a	nuevo	preparando	2026-12-19 23:05:49.787744-03	dfd21166-4e71-4f61-9129-395e69f772d8
485	06f5b063-5e60-4752-b75a-b487c3a2f48a	preparando	listo	2026-12-19 23:05:53.927024-03	dfd21166-4e71-4f61-9129-395e69f772d8
486	06f5b063-5e60-4752-b75a-b487c3a2f48a	listo	entregado	2026-12-19 23:21:35.435548-03	3e48deac-9672-4089-8718-47eedb8b61fb
487	27f81893-fd5f-4887-a28d-755ab79af0ae	\N	entregado	2026-12-20 00:31:27.909103-03	3e48deac-9672-4089-8718-47eedb8b61fb
488	f155fc88-e153-44ce-8a0d-1f9e192a8137	\N	nuevo	2026-12-20 22:36:00.966342-03	3e48deac-9672-4089-8718-47eedb8b61fb
489	f155fc88-e153-44ce-8a0d-1f9e192a8137	nuevo	preparando	2026-12-20 22:40:38.865531-03	dfd21166-4e71-4f61-9129-395e69f772d8
490	0a97f7c8-016c-4e82-8ca6-410bf0e171a4	\N	nuevo	2026-12-20 22:42:24.554271-03	3e48deac-9672-4089-8718-47eedb8b61fb
491	0a97f7c8-016c-4e82-8ca6-410bf0e171a4	nuevo	preparando	2026-12-20 22:42:29.935804-03	dfd21166-4e71-4f61-9129-395e69f772d8
492	f155fc88-e153-44ce-8a0d-1f9e192a8137	preparando	listo	2026-12-20 22:59:35.911475-03	dfd21166-4e71-4f61-9129-395e69f772d8
493	0a97f7c8-016c-4e82-8ca6-410bf0e171a4	preparando	listo	2026-12-20 22:59:36.950097-03	dfd21166-4e71-4f61-9129-395e69f772d8
494	f155fc88-e153-44ce-8a0d-1f9e192a8137	listo	entregado	2026-12-20 23:02:41.896756-03	3e48deac-9672-4089-8718-47eedb8b61fb
495	0a97f7c8-016c-4e82-8ca6-410bf0e171a4	listo	entregado	2026-12-20 23:02:46.422106-03	3e48deac-9672-4089-8718-47eedb8b61fb
496	ad692239-4691-43bd-973a-ec236fcb75e0	\N	nuevo	2026-12-20 23:11:02.844548-03	3e48deac-9672-4089-8718-47eedb8b61fb
497	ad692239-4691-43bd-973a-ec236fcb75e0	nuevo	preparando	2026-12-20 23:11:15.917946-03	dfd21166-4e71-4f61-9129-395e69f772d8
498	ad692239-4691-43bd-973a-ec236fcb75e0	preparando	listo	2026-12-20 23:14:46.194513-03	dfd21166-4e71-4f61-9129-395e69f772d8
499	ad692239-4691-43bd-973a-ec236fcb75e0	listo	entregado	2026-12-20 23:34:36.407843-03	3e48deac-9672-4089-8718-47eedb8b61fb
500	a785b7bd-7b15-41ec-afc0-7e024318734f	\N	entregado	2026-12-20 23:50:02.64036-03	3e48deac-9672-4089-8718-47eedb8b61fb
501	792f3d7a-db7d-48d9-be62-54f5a4950a7a	\N	nuevo	2026-12-21 00:23:40.518845-03	3e48deac-9672-4089-8718-47eedb8b61fb
502	5b617b83-a026-4355-9e12-9d7adaa81c98	\N	nuevo	2026-12-21 00:32:28.067079-03	3e48deac-9672-4089-8718-47eedb8b61fb
503	c8e6283c-11c6-41c7-be5e-076e8576b53e	\N	nuevo	2026-12-21 00:41:59.723386-03	3e48deac-9672-4089-8718-47eedb8b61fb
504	792f3d7a-db7d-48d9-be62-54f5a4950a7a	nuevo	listo	2026-12-21 00:42:23.909697-03	3e48deac-9672-4089-8718-47eedb8b61fb
505	792f3d7a-db7d-48d9-be62-54f5a4950a7a	listo	entregado	2026-12-21 00:42:26.147207-03	3e48deac-9672-4089-8718-47eedb8b61fb
506	5b617b83-a026-4355-9e12-9d7adaa81c98	nuevo	listo	2026-12-21 00:52:07.437314-03	3e48deac-9672-4089-8718-47eedb8b61fb
507	5b617b83-a026-4355-9e12-9d7adaa81c98	listo	entregado	2026-12-21 00:52:11.163105-03	3e48deac-9672-4089-8718-47eedb8b61fb
508	c8e6283c-11c6-41c7-be5e-076e8576b53e	nuevo	listo	2026-12-21 00:55:20.390377-03	3e48deac-9672-4089-8718-47eedb8b61fb
509	c8e6283c-11c6-41c7-be5e-076e8576b53e	listo	entregado	2026-12-21 00:55:21.563739-03	3e48deac-9672-4089-8718-47eedb8b61fb
510	6097f2cf-7196-4dd5-9613-e62f57634400	\N	nuevo	2026-12-21 18:07:50.320705-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
511	6097f2cf-7196-4dd5-9613-e62f57634400	nuevo	cancelado	2026-12-21 18:08:07.608267-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
512	cda51249-dad6-46c9-80e2-3452f374d4ab	\N	nuevo	2026-12-22 21:51:37.022049-03	3e48deac-9672-4089-8718-47eedb8b61fb
513	cda51249-dad6-46c9-80e2-3452f374d4ab	nuevo	listo	2026-12-22 21:51:39.834192-03	3e48deac-9672-4089-8718-47eedb8b61fb
514	cda51249-dad6-46c9-80e2-3452f374d4ab	listo	entregado	2026-12-22 21:51:40.804062-03	3e48deac-9672-4089-8718-47eedb8b61fb
515	62e810b2-36b7-4e44-a0bc-987c90df16b9	\N	nuevo	2026-12-22 21:51:54.757547-03	3e48deac-9672-4089-8718-47eedb8b61fb
516	62e810b2-36b7-4e44-a0bc-987c90df16b9	nuevo	preparando	2026-12-22 21:52:36.000703-03	dfd21166-4e71-4f61-9129-395e69f772d8
517	62e810b2-36b7-4e44-a0bc-987c90df16b9	preparando	listo	2026-12-22 21:55:31.505827-03	dfd21166-4e71-4f61-9129-395e69f772d8
518	dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	\N	nuevo	2026-12-22 22:12:37.310916-03	3e48deac-9672-4089-8718-47eedb8b61fb
519	dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	nuevo	preparando	2026-12-22 22:15:41.871581-03	dfd21166-4e71-4f61-9129-395e69f772d8
520	62e810b2-36b7-4e44-a0bc-987c90df16b9	listo	entregado	2026-12-22 22:18:43.94798-03	3e48deac-9672-4089-8718-47eedb8b61fb
521	dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	preparando	listo	2026-12-22 22:24:46.772898-03	dfd21166-4e71-4f61-9129-395e69f772d8
522	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	\N	nuevo	2026-12-22 22:39:49.132909-03	3e48deac-9672-4089-8718-47eedb8b61fb
523	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	nuevo	preparando	2026-12-22 22:40:30.602881-03	dfd21166-4e71-4f61-9129-395e69f772d8
524	df2a9d64-a4a4-4e3d-928e-05954d05a44c	\N	nuevo	2026-12-22 22:41:52.163697-03	3e48deac-9672-4089-8718-47eedb8b61fb
525	df2a9d64-a4a4-4e3d-928e-05954d05a44c	nuevo	preparando	2026-12-22 22:42:24.667673-03	dfd21166-4e71-4f61-9129-395e69f772d8
526	dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	listo	entregado	2026-12-22 22:57:12.910623-03	3e48deac-9672-4089-8718-47eedb8b61fb
527	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	preparando	listo	2026-12-22 22:59:44.343749-03	dfd21166-4e71-4f61-9129-395e69f772d8
528	df2a9d64-a4a4-4e3d-928e-05954d05a44c	preparando	listo	2026-12-22 22:59:45.305342-03	dfd21166-4e71-4f61-9129-395e69f772d8
529	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	listo	entregado	2026-12-22 23:17:08.39247-03	3e48deac-9672-4089-8718-47eedb8b61fb
530	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	\N	nuevo	2026-12-22 23:18:01.572734-03	3e48deac-9672-4089-8718-47eedb8b61fb
531	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	nuevo	preparando	2026-12-22 23:18:10.398111-03	dfd21166-4e71-4f61-9129-395e69f772d8
532	df2a9d64-a4a4-4e3d-928e-05954d05a44c	listo	entregado	2026-12-22 23:18:56.917283-03	3e48deac-9672-4089-8718-47eedb8b61fb
533	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	preparando	listo	2026-12-22 23:35:41.044655-03	3e48deac-9672-4089-8718-47eedb8b61fb
534	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	listo	entregado	2026-12-22 23:35:41.845868-03	3e48deac-9672-4089-8718-47eedb8b61fb
535	7a1b5766-f8c0-4ab0-90fd-3960e7c8df06	\N	nuevo	2026-12-23 21:34:24.64054-03	3e48deac-9672-4089-8718-47eedb8b61fb
536	7a1b5766-f8c0-4ab0-90fd-3960e7c8df06	nuevo	preparando	2026-12-23 21:34:29.425394-03	dfd21166-4e71-4f61-9129-395e69f772d8
537	7a1b5766-f8c0-4ab0-90fd-3960e7c8df06	preparando	listo	2026-12-23 21:42:31.255173-03	dfd21166-4e71-4f61-9129-395e69f772d8
538	7a1b5766-f8c0-4ab0-90fd-3960e7c8df06	listo	entregado	2026-12-23 22:59:51.456717-03	3e48deac-9672-4089-8718-47eedb8b61fb
539	83b8c717-a654-41f6-b78e-ccbf58cb72df	\N	nuevo	2026-12-23 22:59:55.650433-03	3e48deac-9672-4089-8718-47eedb8b61fb
540	83b8c717-a654-41f6-b78e-ccbf58cb72df	nuevo	preparando	2026-12-23 23:01:41.146455-03	dfd21166-4e71-4f61-9129-395e69f772d8
541	c2417df9-4981-44d6-8c8c-855e7a1ccfeb	\N	nuevo	2026-12-23 23:06:07.599318-03	3e48deac-9672-4089-8718-47eedb8b61fb
542	c2417df9-4981-44d6-8c8c-855e7a1ccfeb	nuevo	preparando	2026-12-23 23:07:55.814848-03	dfd21166-4e71-4f61-9129-395e69f772d8
543	83b8c717-a654-41f6-b78e-ccbf58cb72df	preparando	listo	2026-12-23 23:12:42.118158-03	dfd21166-4e71-4f61-9129-395e69f772d8
544	a9ac46b3-42cc-44d8-896c-2e35c53cd89c	\N	nuevo	2026-12-23 23:15:07.004582-03	3e48deac-9672-4089-8718-47eedb8b61fb
545	c2417df9-4981-44d6-8c8c-855e7a1ccfeb	preparando	listo	2026-12-23 23:15:36.235381-03	dfd21166-4e71-4f61-9129-395e69f772d8
546	a9ac46b3-42cc-44d8-896c-2e35c53cd89c	nuevo	preparando	2026-12-23 23:15:37.487601-03	dfd21166-4e71-4f61-9129-395e69f772d8
547	a9ac46b3-42cc-44d8-896c-2e35c53cd89c	preparando	listo	2026-12-23 23:23:36.745753-03	dfd21166-4e71-4f61-9129-395e69f772d8
548	83b8c717-a654-41f6-b78e-ccbf58cb72df	listo	entregado	2026-12-23 23:30:35.818287-03	3e48deac-9672-4089-8718-47eedb8b61fb
549	c2417df9-4981-44d6-8c8c-855e7a1ccfeb	listo	entregado	2026-12-23 23:30:40.406597-03	3e48deac-9672-4089-8718-47eedb8b61fb
550	c71f5917-4a9a-47b6-911d-0e3ab0768dbc	\N	nuevo	2026-12-23 23:33:51.894038-03	3e48deac-9672-4089-8718-47eedb8b61fb
551	c71f5917-4a9a-47b6-911d-0e3ab0768dbc	nuevo	preparando	2026-12-23 23:36:08.794339-03	dfd21166-4e71-4f61-9129-395e69f772d8
552	c71f5917-4a9a-47b6-911d-0e3ab0768dbc	preparando	listo	2026-12-23 23:36:11.058511-03	dfd21166-4e71-4f61-9129-395e69f772d8
553	a9ac46b3-42cc-44d8-896c-2e35c53cd89c	listo	entregado	2026-12-23 23:58:12.981724-03	3e48deac-9672-4089-8718-47eedb8b61fb
554	c71f5917-4a9a-47b6-911d-0e3ab0768dbc	listo	entregado	2026-12-23 23:58:16.251188-03	3e48deac-9672-4089-8718-47eedb8b61fb
555	aaff855f-2af3-4b05-a816-ed80f26e845d	\N	nuevo	2026-12-25 20:15:45.617737-03	3e48deac-9672-4089-8718-47eedb8b61fb
556	eacf5fb1-0445-4613-9185-2313f088a6b1	\N	entregado	2026-12-25 20:18:25.194419-03	3e48deac-9672-4089-8718-47eedb8b61fb
557	aaff855f-2af3-4b05-a816-ed80f26e845d	nuevo	preparando	2026-12-25 20:19:29.748877-03	dfd21166-4e71-4f61-9129-395e69f772d8
558	aaff855f-2af3-4b05-a816-ed80f26e845d	preparando	listo	2026-12-25 20:37:07.348344-03	dfd21166-4e71-4f61-9129-395e69f772d8
559	aaff855f-2af3-4b05-a816-ed80f26e845d	listo	entregado	2026-12-25 21:11:52.62335-03	3e48deac-9672-4089-8718-47eedb8b61fb
560	8bc33ab7-81fa-4aa5-8e4e-038974cdddb9	\N	nuevo	2026-12-25 21:29:11.950345-03	3e48deac-9672-4089-8718-47eedb8b61fb
561	8bc33ab7-81fa-4aa5-8e4e-038974cdddb9	nuevo	preparando	2026-12-25 21:32:59.197649-03	dfd21166-4e71-4f61-9129-395e69f772d8
562	37639975-4bc8-408b-8e7e-aa69de855731	\N	nuevo	2026-12-25 21:37:34.976474-03	3e48deac-9672-4089-8718-47eedb8b61fb
563	37639975-4bc8-408b-8e7e-aa69de855731	nuevo	preparando	2026-12-25 21:41:47.513522-03	dfd21166-4e71-4f61-9129-395e69f772d8
564	8bc33ab7-81fa-4aa5-8e4e-038974cdddb9	preparando	listo	2026-12-25 21:54:26.033248-03	dfd21166-4e71-4f61-9129-395e69f772d8
565	8bc33ab7-81fa-4aa5-8e4e-038974cdddb9	listo	entregado	2026-12-25 21:56:08.035048-03	3e48deac-9672-4089-8718-47eedb8b61fb
566	37639975-4bc8-408b-8e7e-aa69de855731	preparando	listo	2026-12-25 22:11:02.128638-03	dfd21166-4e71-4f61-9129-395e69f772d8
567	853d97ac-c94a-4a73-81ef-d82bd146a48d	\N	nuevo	2026-12-25 22:15:03.837836-03	3e48deac-9672-4089-8718-47eedb8b61fb
568	853d97ac-c94a-4a73-81ef-d82bd146a48d	nuevo	preparando	2026-12-25 22:15:08.468694-03	dfd21166-4e71-4f61-9129-395e69f772d8
569	37639975-4bc8-408b-8e7e-aa69de855731	listo	entregado	2026-12-25 22:21:24.998086-03	3e48deac-9672-4089-8718-47eedb8b61fb
570	853d97ac-c94a-4a73-81ef-d82bd146a48d	preparando	listo	2026-12-25 22:25:56.102715-03	dfd21166-4e71-4f61-9129-395e69f772d8
571	41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	\N	nuevo	2026-12-25 22:35:10.10499-03	3e48deac-9672-4089-8718-47eedb8b61fb
572	41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	nuevo	preparando	2026-12-25 22:35:21.925103-03	dfd21166-4e71-4f61-9129-395e69f772d8
573	853d97ac-c94a-4a73-81ef-d82bd146a48d	listo	entregado	2026-12-25 22:37:25.542928-03	3e48deac-9672-4089-8718-47eedb8b61fb
574	8ee424ec-ee8d-404d-854a-cc528a2226b0	\N	nuevo	2026-12-25 23:00:58.959244-03	3e48deac-9672-4089-8718-47eedb8b61fb
575	41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	preparando	listo	2026-12-25 23:01:46.937864-03	dfd21166-4e71-4f61-9129-395e69f772d8
576	8ee424ec-ee8d-404d-854a-cc528a2226b0	nuevo	preparando	2026-12-25 23:01:50.402663-03	dfd21166-4e71-4f61-9129-395e69f772d8
577	41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	listo	entregado	2026-12-25 23:01:51.25234-03	3e48deac-9672-4089-8718-47eedb8b61fb
578	7c4baaeb-b233-4b9a-a261-24478ee4d263	\N	nuevo	2026-12-25 23:04:21.654629-03	3e48deac-9672-4089-8718-47eedb8b61fb
579	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	\N	nuevo	2026-12-25 23:06:27.660827-03	3e48deac-9672-4089-8718-47eedb8b61fb
580	7c4baaeb-b233-4b9a-a261-24478ee4d263	nuevo	preparando	2026-12-25 23:08:31.428777-03	dfd21166-4e71-4f61-9129-395e69f772d8
581	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	nuevo	preparando	2026-12-25 23:29:44.189944-03	dfd21166-4e71-4f61-9129-395e69f772d8
582	7c4baaeb-b233-4b9a-a261-24478ee4d263	preparando	listo	2026-12-25 23:29:47.254623-03	dfd21166-4e71-4f61-9129-395e69f772d8
583	8ee424ec-ee8d-404d-854a-cc528a2226b0	preparando	listo	2026-12-25 23:29:47.650205-03	dfd21166-4e71-4f61-9129-395e69f772d8
584	8ee424ec-ee8d-404d-854a-cc528a2226b0	listo	entregado	2026-12-25 23:30:39.475731-03	3e48deac-9672-4089-8718-47eedb8b61fb
585	7c4baaeb-b233-4b9a-a261-24478ee4d263	listo	entregado	2026-12-25 23:36:02.597294-03	3e48deac-9672-4089-8718-47eedb8b61fb
586	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	preparando	listo	2026-12-25 23:43:28.341087-03	dfd21166-4e71-4f61-9129-395e69f772d8
587	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	listo	entregado	2026-12-25 23:44:52.872154-03	3e48deac-9672-4089-8718-47eedb8b61fb
588	7c58fc19-3f86-47e0-a67f-b37ab086c92e	\N	nuevo	2026-12-25 23:49:44.977875-03	3e48deac-9672-4089-8718-47eedb8b61fb
589	7c58fc19-3f86-47e0-a67f-b37ab086c92e	nuevo	preparando	2026-12-25 23:50:30.367954-03	dfd21166-4e71-4f61-9129-395e69f772d8
590	7c58fc19-3f86-47e0-a67f-b37ab086c92e	preparando	listo	2026-12-26 00:07:33.47476-03	dfd21166-4e71-4f61-9129-395e69f772d8
591	7c58fc19-3f86-47e0-a67f-b37ab086c92e	listo	entregado	2026-12-26 00:22:04.316168-03	3e48deac-9672-4089-8718-47eedb8b61fb
592	167e46fb-77ce-49e1-b1c2-6722dac52b93	\N	nuevo	2026-12-26 00:22:13.420233-03	3e48deac-9672-4089-8718-47eedb8b61fb
593	167e46fb-77ce-49e1-b1c2-6722dac52b93	nuevo	listo	2026-12-26 01:01:52.133394-03	3e48deac-9672-4089-8718-47eedb8b61fb
594	167e46fb-77ce-49e1-b1c2-6722dac52b93	listo	entregado	2026-12-26 01:01:59.489066-03	3e48deac-9672-4089-8718-47eedb8b61fb
595	4233bddc-5e66-4008-8a25-84e02b24d5e3	\N	nuevo	2026-12-26 22:19:00.918018-03	3e48deac-9672-4089-8718-47eedb8b61fb
596	4233bddc-5e66-4008-8a25-84e02b24d5e3	nuevo	listo	2026-12-26 23:40:25.263331-03	3e48deac-9672-4089-8718-47eedb8b61fb
597	4233bddc-5e66-4008-8a25-84e02b24d5e3	listo	entregado	2026-12-26 23:40:26.116727-03	3e48deac-9672-4089-8718-47eedb8b61fb
598	b1288ec7-c3a9-4a52-be0a-91bd358a2c0e	\N	nuevo	2026-12-26 23:42:22.294487-03	3e48deac-9672-4089-8718-47eedb8b61fb
599	b1288ec7-c3a9-4a52-be0a-91bd358a2c0e	nuevo	listo	2026-12-26 23:42:25.434545-03	3e48deac-9672-4089-8718-47eedb8b61fb
600	b1288ec7-c3a9-4a52-be0a-91bd358a2c0e	listo	entregado	2026-12-27 00:17:41.398692-03	3e48deac-9672-4089-8718-47eedb8b61fb
601	d636184e-5046-4c1e-b3c9-ac973f8b29b9	\N	nuevo	2026-12-27 00:17:52.137974-03	3e48deac-9672-4089-8718-47eedb8b61fb
602	d636184e-5046-4c1e-b3c9-ac973f8b29b9	nuevo	listo	2026-12-27 00:18:58.490875-03	3e48deac-9672-4089-8718-47eedb8b61fb
603	d636184e-5046-4c1e-b3c9-ac973f8b29b9	listo	entregado	2026-12-27 00:38:15.712982-03	3e48deac-9672-4089-8718-47eedb8b61fb
604	fc19bb61-0b56-4bae-8faa-cdbca8015cce	\N	nuevo	2026-12-27 21:14:02.210508-03	3e48deac-9672-4089-8718-47eedb8b61fb
605	fc19bb61-0b56-4bae-8faa-cdbca8015cce	nuevo	preparando	2026-12-27 21:23:22.398485-03	dfd21166-4e71-4f61-9129-395e69f772d8
606	fc19bb61-0b56-4bae-8faa-cdbca8015cce	preparando	listo	2026-12-27 21:23:23.355536-03	dfd21166-4e71-4f61-9129-395e69f772d8
607	5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	\N	nuevo	2026-12-27 21:25:31.857023-03	3e48deac-9672-4089-8718-47eedb8b61fb
608	5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	nuevo	preparando	2026-12-27 21:26:33.888358-03	dfd21166-4e71-4f61-9129-395e69f772d8
609	5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	preparando	listo	2026-12-27 21:26:35.553305-03	dfd21166-4e71-4f61-9129-395e69f772d8
610	5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	listo	entregado	2026-12-27 22:05:11.413157-03	3e48deac-9672-4089-8718-47eedb8b61fb
611	fc19bb61-0b56-4bae-8faa-cdbca8015cce	listo	entregado	2026-12-27 22:07:48.828572-03	3e48deac-9672-4089-8718-47eedb8b61fb
612	a39416d9-3bfb-47b9-9afa-c98248d98552	\N	nuevo	2026-12-27 22:07:52.907686-03	3e48deac-9672-4089-8718-47eedb8b61fb
613	a39416d9-3bfb-47b9-9afa-c98248d98552	nuevo	preparando	2026-12-27 22:08:07.969221-03	dfd21166-4e71-4f61-9129-395e69f772d8
614	a0f87313-d73d-4998-8e75-43cc2e2ff842	\N	nuevo	2026-12-27 22:19:56.655623-03	3e48deac-9672-4089-8718-47eedb8b61fb
615	eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	\N	nuevo	2026-12-27 22:21:25.555073-03	3e48deac-9672-4089-8718-47eedb8b61fb
616	a39416d9-3bfb-47b9-9afa-c98248d98552	preparando	listo	2026-12-27 22:24:55.855078-03	dfd21166-4e71-4f61-9129-395e69f772d8
617	a0f87313-d73d-4998-8e75-43cc2e2ff842	nuevo	preparando	2026-12-27 22:24:57.535646-03	dfd21166-4e71-4f61-9129-395e69f772d8
618	eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	nuevo	preparando	2026-12-27 22:24:58.536648-03	dfd21166-4e71-4f61-9129-395e69f772d8
619	a39416d9-3bfb-47b9-9afa-c98248d98552	listo	entregado	2026-12-27 22:26:59.426284-03	3e48deac-9672-4089-8718-47eedb8b61fb
620	eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	preparando	listo	2026-12-27 22:41:23.848185-03	3e48deac-9672-4089-8718-47eedb8b61fb
621	eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	listo	entregado	2026-12-27 22:41:31.504266-03	3e48deac-9672-4089-8718-47eedb8b61fb
622	a0f87313-d73d-4998-8e75-43cc2e2ff842	preparando	listo	2026-12-27 22:43:33.25749-03	3e48deac-9672-4089-8718-47eedb8b61fb
623	a0f87313-d73d-4998-8e75-43cc2e2ff842	listo	entregado	2026-12-27 22:43:34.07994-03	3e48deac-9672-4089-8718-47eedb8b61fb
624	1fa430d4-564e-464c-a9c9-13fb04f8f605	\N	nuevo	2026-12-27 22:57:46.24618-03	3e48deac-9672-4089-8718-47eedb8b61fb
625	1fa430d4-564e-464c-a9c9-13fb04f8f605	nuevo	preparando	2026-12-27 22:57:57.901046-03	dfd21166-4e71-4f61-9129-395e69f772d8
626	1d447fed-a634-4bc1-9700-eeb9e362bced	\N	nuevo	2026-12-27 22:59:21.401326-03	3e48deac-9672-4089-8718-47eedb8b61fb
627	1d447fed-a634-4bc1-9700-eeb9e362bced	nuevo	preparando	2026-12-27 22:59:23.744343-03	dfd21166-4e71-4f61-9129-395e69f772d8
628	1fa430d4-564e-464c-a9c9-13fb04f8f605	preparando	listo	2026-12-27 23:06:30.715478-03	dfd21166-4e71-4f61-9129-395e69f772d8
629	1d447fed-a634-4bc1-9700-eeb9e362bced	preparando	listo	2026-12-27 23:06:31.285499-03	dfd21166-4e71-4f61-9129-395e69f772d8
630	1d447fed-a634-4bc1-9700-eeb9e362bced	listo	entregado	2026-12-27 23:13:03.719932-03	3e48deac-9672-4089-8718-47eedb8b61fb
631	1fa430d4-564e-464c-a9c9-13fb04f8f605	listo	entregado	2026-12-27 23:13:04.361054-03	3e48deac-9672-4089-8718-47eedb8b61fb
632	ec77a92f-6a2f-415f-9e9f-3752816b6c78	\N	nuevo	2026-12-29 20:54:12.849864-03	3e48deac-9672-4089-8718-47eedb8b61fb
633	ec77a92f-6a2f-415f-9e9f-3752816b6c78	nuevo	preparando	2026-12-29 21:01:07.038271-03	dfd21166-4e71-4f61-9129-395e69f772d8
634	ec77a92f-6a2f-415f-9e9f-3752816b6c78	preparando	listo	2026-12-29 21:06:15.55267-03	dfd21166-4e71-4f61-9129-395e69f772d8
635	ec77a92f-6a2f-415f-9e9f-3752816b6c78	listo	entregado	2026-12-29 21:44:16.613576-03	3e48deac-9672-4089-8718-47eedb8b61fb
636	4a8c1620-823a-4ab5-81cd-7f6ba45c443c	\N	nuevo	2026-12-29 21:44:24.879796-03	3e48deac-9672-4089-8718-47eedb8b61fb
637	4a8c1620-823a-4ab5-81cd-7f6ba45c443c	nuevo	preparando	2026-12-29 21:45:23.605972-03	dfd21166-4e71-4f61-9129-395e69f772d8
638	2d22f628-2415-4587-813a-94c368eabd34	\N	nuevo	2026-12-29 21:46:13.099008-03	3e48deac-9672-4089-8718-47eedb8b61fb
639	2d22f628-2415-4587-813a-94c368eabd34	nuevo	preparando	2026-12-29 21:46:25.155374-03	dfd21166-4e71-4f61-9129-395e69f772d8
640	4a8c1620-823a-4ab5-81cd-7f6ba45c443c	preparando	listo	2026-12-29 21:56:35.311712-03	dfd21166-4e71-4f61-9129-395e69f772d8
641	2d22f628-2415-4587-813a-94c368eabd34	preparando	listo	2026-12-29 21:56:36.566243-03	dfd21166-4e71-4f61-9129-395e69f772d8
642	4a8c1620-823a-4ab5-81cd-7f6ba45c443c	listo	entregado	2026-12-29 22:11:01.162746-03	3e48deac-9672-4089-8718-47eedb8b61fb
643	b10f03d7-6794-425c-8d46-9a8068b26a74	\N	nuevo	2026-12-29 22:11:09.19833-03	3e48deac-9672-4089-8718-47eedb8b61fb
644	b10f03d7-6794-425c-8d46-9a8068b26a74	nuevo	preparando	2026-12-29 22:12:27.219015-03	dfd21166-4e71-4f61-9129-395e69f772d8
645	8b68c75e-6abe-4fe7-8e6c-4350f3cb7e43	\N	nuevo	2026-12-29 22:15:16.536094-03	3e48deac-9672-4089-8718-47eedb8b61fb
646	b10f03d7-6794-425c-8d46-9a8068b26a74	preparando	listo	2026-12-29 22:20:26.570301-03	dfd21166-4e71-4f61-9129-395e69f772d8
647	8b68c75e-6abe-4fe7-8e6c-4350f3cb7e43	nuevo	preparando	2026-12-29 22:20:27.799581-03	dfd21166-4e71-4f61-9129-395e69f772d8
648	8b68c75e-6abe-4fe7-8e6c-4350f3cb7e43	preparando	listo	2026-12-29 22:24:30.251749-03	dfd21166-4e71-4f61-9129-395e69f772d8
649	b10f03d7-6794-425c-8d46-9a8068b26a74	listo	entregado	2026-12-29 22:30:57.897225-03	3e48deac-9672-4089-8718-47eedb8b61fb
650	2d22f628-2415-4587-813a-94c368eabd34	listo	entregado	2026-12-29 22:32:29.080352-03	3e48deac-9672-4089-8718-47eedb8b61fb
651	8b68c75e-6abe-4fe7-8e6c-4350f3cb7e43	listo	entregado	2026-12-29 22:32:35.680399-03	3e48deac-9672-4089-8718-47eedb8b61fb
652	ee93ff63-602c-4b31-b6d2-d3ee5f2e90d7	\N	nuevo	2026-12-29 23:04:55.313603-03	3e48deac-9672-4089-8718-47eedb8b61fb
653	ee93ff63-602c-4b31-b6d2-d3ee5f2e90d7	nuevo	preparando	2026-12-29 23:07:42.234531-03	dfd21166-4e71-4f61-9129-395e69f772d8
654	ee93ff63-602c-4b31-b6d2-d3ee5f2e90d7	preparando	listo	2026-12-29 23:07:43.149765-03	dfd21166-4e71-4f61-9129-395e69f772d8
655	ee93ff63-602c-4b31-b6d2-d3ee5f2e90d7	listo	entregado	2026-12-29 23:24:08.126482-03	3e48deac-9672-4089-8718-47eedb8b61fb
656	485da9a6-9716-4746-a0f5-f576e557bfd4	\N	nuevo	2026-12-30 21:58:28.516141-03	3e48deac-9672-4089-8718-47eedb8b61fb
657	485da9a6-9716-4746-a0f5-f576e557bfd4	nuevo	preparando	2026-12-30 21:58:46.188068-03	dfd21166-4e71-4f61-9129-395e69f772d8
658	485da9a6-9716-4746-a0f5-f576e557bfd4	preparando	listo	2026-12-30 22:06:52.519622-03	dfd21166-4e71-4f61-9129-395e69f772d8
659	e58195d6-2ad2-491b-8655-5987ffe25547	\N	nuevo	2026-12-30 22:15:33.210534-03	3e48deac-9672-4089-8718-47eedb8b61fb
660	e58195d6-2ad2-491b-8655-5987ffe25547	nuevo	preparando	2026-12-30 22:20:45.512421-03	dfd21166-4e71-4f61-9129-395e69f772d8
661	e58195d6-2ad2-491b-8655-5987ffe25547	preparando	listo	2026-12-30 22:20:46.197195-03	dfd21166-4e71-4f61-9129-395e69f772d8
662	ceb68af2-bddc-4ed0-b4a1-d766224c2a41	\N	nuevo	2026-12-30 22:25:21.885371-03	3e48deac-9672-4089-8718-47eedb8b61fb
663	ceb68af2-bddc-4ed0-b4a1-d766224c2a41	nuevo	preparando	2026-12-30 22:25:34.808877-03	dfd21166-4e71-4f61-9129-395e69f772d8
664	485da9a6-9716-4746-a0f5-f576e557bfd4	listo	entregado	2026-12-30 22:26:28.667025-03	3e48deac-9672-4089-8718-47eedb8b61fb
665	76037859-fd7c-47ab-8ed7-8e01fd7ea015	\N	nuevo	2026-12-30 22:28:34.099882-03	3e48deac-9672-4089-8718-47eedb8b61fb
666	76037859-fd7c-47ab-8ed7-8e01fd7ea015	nuevo	preparando	2026-12-30 22:28:47.77308-03	dfd21166-4e71-4f61-9129-395e69f772d8
667	ceb68af2-bddc-4ed0-b4a1-d766224c2a41	preparando	listo	2026-12-30 22:39:47.559465-03	dfd21166-4e71-4f61-9129-395e69f772d8
668	76037859-fd7c-47ab-8ed7-8e01fd7ea015	preparando	listo	2026-12-30 22:39:48.189809-03	dfd21166-4e71-4f61-9129-395e69f772d8
669	76037859-fd7c-47ab-8ed7-8e01fd7ea015	listo	entregado	2026-12-30 22:44:34.037964-03	3e48deac-9672-4089-8718-47eedb8b61fb
670	c0dfafa1-4434-45f2-b54b-78cb82324d01	\N	nuevo	2026-12-30 22:47:37.960919-03	3e48deac-9672-4089-8718-47eedb8b61fb
671	c0dfafa1-4434-45f2-b54b-78cb82324d01	nuevo	preparando	2026-12-30 22:47:41.542143-03	dfd21166-4e71-4f61-9129-395e69f772d8
672	ceb68af2-bddc-4ed0-b4a1-d766224c2a41	listo	entregado	2026-12-30 22:51:06.494842-03	3e48deac-9672-4089-8718-47eedb8b61fb
673	c0dfafa1-4434-45f2-b54b-78cb82324d01	preparando	listo	2026-12-30 22:52:21.155035-03	dfd21166-4e71-4f61-9129-395e69f772d8
674	e58195d6-2ad2-491b-8655-5987ffe25547	listo	entregado	2026-12-30 22:59:30.639414-03	3e48deac-9672-4089-8718-47eedb8b61fb
675	c0dfafa1-4434-45f2-b54b-78cb82324d01	listo	entregado	2026-12-30 23:20:24.325969-03	3e48deac-9672-4089-8718-47eedb8b61fb
676	407a91bd-2029-4373-ae60-e074b73d19b3	\N	nuevo	2027-01-01 21:12:06.820609-03	3e48deac-9672-4089-8718-47eedb8b61fb
677	8a55af92-834d-4a75-afa2-f643690b7670	\N	nuevo	2027-01-01 21:13:57.253849-03	3e48deac-9672-4089-8718-47eedb8b61fb
678	407a91bd-2029-4373-ae60-e074b73d19b3	nuevo	preparando	2027-01-01 21:14:32.833308-03	dfd21166-4e71-4f61-9129-395e69f772d8
679	8a55af92-834d-4a75-afa2-f643690b7670	nuevo	preparando	2027-01-01 21:14:33.886907-03	dfd21166-4e71-4f61-9129-395e69f772d8
680	407a91bd-2029-4373-ae60-e074b73d19b3	preparando	listo	2027-01-01 21:23:17.660781-03	dfd21166-4e71-4f61-9129-395e69f772d8
681	8a55af92-834d-4a75-afa2-f643690b7670	preparando	listo	2027-01-01 21:23:19.524287-03	dfd21166-4e71-4f61-9129-395e69f772d8
682	8a55af92-834d-4a75-afa2-f643690b7670	listo	entregado	2027-01-01 21:36:05.578752-03	3e48deac-9672-4089-8718-47eedb8b61fb
683	407a91bd-2029-4373-ae60-e074b73d19b3	listo	entregado	2027-01-01 21:37:27.738084-03	3e48deac-9672-4089-8718-47eedb8b61fb
684	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	\N	nuevo	2027-01-01 21:46:30.792338-03	3e48deac-9672-4089-8718-47eedb8b61fb
685	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	nuevo	preparando	2027-01-01 21:47:04.182078-03	dfd21166-4e71-4f61-9129-395e69f772d8
686	ae390769-86d3-4529-9bf4-acee2f6d7703	\N	nuevo	2027-01-01 21:47:29.301115-03	3e48deac-9672-4089-8718-47eedb8b61fb
687	ae390769-86d3-4529-9bf4-acee2f6d7703	nuevo	cancelado	2027-01-01 21:47:57.801866-03	3e48deac-9672-4089-8718-47eedb8b61fb
688	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	preparando	listo	2027-01-01 22:00:59.378947-03	dfd21166-4e71-4f61-9129-395e69f772d8
689	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	listo	entregado	2027-01-01 22:03:23.209045-03	3e48deac-9672-4089-8718-47eedb8b61fb
690	ba14054f-f94a-48a1-9ddd-79735c84cd9c	\N	nuevo	2027-01-01 22:28:54.054118-03	3e48deac-9672-4089-8718-47eedb8b61fb
691	ba14054f-f94a-48a1-9ddd-79735c84cd9c	nuevo	preparando	2027-01-01 22:30:20.182629-03	dfd21166-4e71-4f61-9129-395e69f772d8
692	32df829c-fe5b-4d5b-8ce2-a4d528a828e2	\N	nuevo	2027-01-01 22:39:18.349717-03	3e48deac-9672-4089-8718-47eedb8b61fb
693	32df829c-fe5b-4d5b-8ce2-a4d528a828e2	nuevo	preparando	2027-01-01 22:39:26.836448-03	dfd21166-4e71-4f61-9129-395e69f772d8
694	ba14054f-f94a-48a1-9ddd-79735c84cd9c	preparando	listo	2027-01-01 22:39:28.10342-03	dfd21166-4e71-4f61-9129-395e69f772d8
695	b9235a99-026b-4071-8528-4ef16ed3ec99	\N	nuevo	2027-01-01 22:44:03.316143-03	3e48deac-9672-4089-8718-47eedb8b61fb
696	9bcde44d-916d-4e91-9174-eb92706ffc39	\N	nuevo	2027-01-01 22:44:35.213463-03	3e48deac-9672-4089-8718-47eedb8b61fb
697	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	\N	nuevo	2027-01-01 22:48:21.426633-03	3e48deac-9672-4089-8718-47eedb8b61fb
698	ba14054f-f94a-48a1-9ddd-79735c84cd9c	listo	entregado	2027-01-01 22:48:56.492118-03	3e48deac-9672-4089-8718-47eedb8b61fb
699	b9235a99-026b-4071-8528-4ef16ed3ec99	nuevo	preparando	2027-01-01 22:49:00.616298-03	dfd21166-4e71-4f61-9129-395e69f772d8
700	9bcde44d-916d-4e91-9174-eb92706ffc39	nuevo	preparando	2027-01-01 22:49:30.883571-03	dfd21166-4e71-4f61-9129-395e69f772d8
701	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	nuevo	preparando	2027-01-01 22:49:31.685586-03	dfd21166-4e71-4f61-9129-395e69f772d8
702	9bcde44d-916d-4e91-9174-eb92706ffc39	preparando	cancelado	2027-01-01 22:50:16.586903-03	3e48deac-9672-4089-8718-47eedb8b61fb
703	1a2611af-29cd-4481-83b5-b20562e3821a	\N	nuevo	2027-01-01 22:50:25.36488-03	3e48deac-9672-4089-8718-47eedb8b61fb
704	1a2611af-29cd-4481-83b5-b20562e3821a	nuevo	preparando	2027-01-01 22:52:25.643377-03	dfd21166-4e71-4f61-9129-395e69f772d8
705	32df829c-fe5b-4d5b-8ce2-a4d528a828e2	preparando	listo	2027-01-01 22:59:54.532873-03	dfd21166-4e71-4f61-9129-395e69f772d8
706	32df829c-fe5b-4d5b-8ce2-a4d528a828e2	listo	entregado	2027-01-01 23:00:25.219799-03	3e48deac-9672-4089-8718-47eedb8b61fb
707	b9235a99-026b-4071-8528-4ef16ed3ec99	preparando	listo	2027-01-01 23:11:48.754354-03	dfd21166-4e71-4f61-9129-395e69f772d8
708	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	preparando	listo	2027-01-01 23:13:01.298332-03	dfd21166-4e71-4f61-9129-395e69f772d8
709	1a2611af-29cd-4481-83b5-b20562e3821a	preparando	listo	2027-01-01 23:13:02.656087-03	dfd21166-4e71-4f61-9129-395e69f772d8
710	b9235a99-026b-4071-8528-4ef16ed3ec99	listo	entregado	2027-01-01 23:13:21.120695-03	3e48deac-9672-4089-8718-47eedb8b61fb
711	1a2611af-29cd-4481-83b5-b20562e3821a	listo	entregado	2027-01-01 23:15:02.626656-03	3e48deac-9672-4089-8718-47eedb8b61fb
712	22ce989b-aeb7-4609-834d-533cae1d5a4d	\N	nuevo	2027-01-01 23:21:27.446959-03	3e48deac-9672-4089-8718-47eedb8b61fb
713	22ce989b-aeb7-4609-834d-533cae1d5a4d	nuevo	preparando	2027-01-01 23:21:31.461463-03	dfd21166-4e71-4f61-9129-395e69f772d8
714	22ce989b-aeb7-4609-834d-533cae1d5a4d	preparando	listo	2027-01-01 23:23:06.432075-03	dfd21166-4e71-4f61-9129-395e69f772d8
715	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	listo	entregado	2027-01-01 23:24:28.249121-03	3e48deac-9672-4089-8718-47eedb8b61fb
716	39a360f3-0077-4dde-a09f-a55e34025c14	\N	nuevo	2027-01-01 23:30:36.666357-03	3e48deac-9672-4089-8718-47eedb8b61fb
717	39a360f3-0077-4dde-a09f-a55e34025c14	nuevo	preparando	2027-01-01 23:31:07.219811-03	dfd21166-4e71-4f61-9129-395e69f772d8
718	39a360f3-0077-4dde-a09f-a55e34025c14	preparando	listo	2027-01-01 23:31:07.764503-03	dfd21166-4e71-4f61-9129-395e69f772d8
719	22ce989b-aeb7-4609-834d-533cae1d5a4d	listo	entregado	2027-01-01 23:41:20.856449-03	3e48deac-9672-4089-8718-47eedb8b61fb
720	39a360f3-0077-4dde-a09f-a55e34025c14	listo	entregado	2027-01-01 23:46:30.790937-03	3e48deac-9672-4089-8718-47eedb8b61fb
\.


--
-- Data for Name: order_lines; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.order_lines (id, order_id, menu_item_id, name, qty, note, unit_price, unit_cost, prep_min, kitchen, components) FROM stdin;
1	c58e3360-54f4-4611-9f7e-2fa6de72a527	6f27c336-f43b-4639-a440-5dbfa9434ea9	Golden	1		4500	3125	10	t	\N
2	270e82f5-f207-4522-a4d2-8393e4be1e1a	0dd915ee-731a-4501-864c-84e94e349a3f	Pizza Muzza	2		9500	5340	10	t	\N
3	270e82f5-f207-4522-a4d2-8393e4be1e1a	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	2		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
4	6163d05e-e570-4fd0-907c-9295930a7556	f01c87da-4a28-4367-91eb-af5b47551826	Promo Muzza	2		7000	5340	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 1, "name": "Pizza Muzza", "kitchen": true}]
5	6163d05e-e570-4fd0-907c-9295930a7556	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	2		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
6	c7ce1da2-07f1-42a7-87c2-fce20c81bcee	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	Promo Doble Bacon Chedar	1		5000	3439	10	t	[{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "qty": 1, "name": "Burger Doble Bacon Cheddar", "kitchen": true}]
7	23de0585-8964-49ed-9b55-97e3a68e6fe3	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	Promo Doble Bacon Chedar	1		5000	3439	10	t	[{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "qty": 1, "name": "Burger Doble Bacon Cheddar", "kitchen": true}]
8	1549433e-8fe8-40c0-a6ff-a8968a274c89	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	Promo Doble Bacon Chedar	3		5000	3439	10	t	[{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "qty": 1, "name": "Burger Doble Bacon Cheddar", "kitchen": true}]
9	1549433e-8fe8-40c0-a6ff-a8968a274c89	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	1		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
10	61dde5b6-5117-43fb-8156-ab025e7210a0	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	2		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
11	275b52e4-6afe-4682-9dbe-56c987082593	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	1		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
12	d7888068-dea1-4a31-afc7-850cd4d1aacb	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	1		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
13	d7888068-dea1-4a31-afc7-850cd4d1aacb	f01c87da-4a28-4367-91eb-af5b47551826	Promo Muzza	1		7000	5340	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 1, "name": "Pizza Muzza", "kitchen": true}]
14	d41f198c-fce2-4ac6-adee-c791989fd7bb	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo	1		15000	6721	10	t	\N
15	d41f198c-fce2-4ac6-adee-c791989fd7bb	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	Promo Doble Bacon Chedar	1		5000	3439	10	t	[{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "qty": 1, "name": "Burger Doble Bacon Cheddar", "kitchen": true}]
16	6b745301-5d14-438a-8c35-e4ce52ebff05	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	1		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
17	f46f4ba8-2686-4821-8d28-103f68f3054e	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	24		1000	429	10	t	\N
18	db5d260b-fa5a-42b3-b6c8-51403ae429cd	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	2		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
19	548e6d9a-eb2a-4454-810e-db0b824a7f26	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	1		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
20	f46f887a-bfd8-42e0-9996-142476588aac	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	Promo Doble Bacon Chedar	1		5000	3439	10	t	[{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "qty": 1, "name": "Burger Doble Bacon Cheddar", "kitchen": true}]
21	f46f887a-bfd8-42e0-9996-142476588aac	f01c87da-4a28-4367-91eb-af5b47551826	Promo Muzza	1		7000	5340	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 1, "name": "Pizza Muzza", "kitchen": true}]
22	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	1		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
23	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	Promo Doble Bacon Chedar	1		5000	3439	10	t	[{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "qty": 1, "name": "Burger Doble Bacon Cheddar", "kitchen": true}]
24	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	f01c87da-4a28-4367-91eb-af5b47551826	Promo Muzza	1		7000	5340	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 1, "name": "Pizza Muzza", "kitchen": true}]
25	998dc45c-bc70-492c-9105-fd5bd4f04f68	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	1		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
26	998dc45c-bc70-492c-9105-fd5bd4f04f68	fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	Promo Doble Bacon Chedar	3		5000	3439	10	t	[{"id": "ec345cf4-fbe5-4f58-b69c-00b5a2a9692d", "qty": 1, "name": "Burger Doble Bacon Cheddar", "kitchen": true}]
27	e7244c43-492b-4575-9480-60734e1467ed	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	2		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
28	4433879f-121e-48b8-b992-ba8daf7deb72	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	1	sin vegetales y sin aderesos	6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
29	4f6e0118-d074-4f34-8dfa-1556ca381547	eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d	Gaseosa Sprite	1		4000	3000	10	f	\N
183	f155fc88-e153-44ce-8a0d-1f9e192a8137	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1000	629	10	t	\N
30	145e7f9f-6748-4af2-8c4c-4001b1df3625	94601575-bf18-4013-8b1b-3d284baf1dbb	Promo 2 burgers + papas	1		6000	5767	10	t	[{"id": "994bdcc1-f71b-4d56-b789-8e2afc3791a7", "qty": 1, "name": "Papas porcion chica", "kitchen": true}, {"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
31	8e2c8dfb-255a-4df5-ba9f-2ec449d42f6e	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5640	10	t	\N
32	82529d94-7ec5-4986-96c1-b858b792466b	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo	1		15000	6721	10	t	\N
33	e159cae4-8ecd-4d65-bf93-104a76980912	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6103	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
34	e159cae4-8ecd-4d65-bf93-104a76980912	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5740	10	t	\N
35	e159cae4-8ecd-4d65-bf93-104a76980912	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo	1		15000	6771	10	t	\N
36	e159cae4-8ecd-4d65-bf93-104a76980912	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1000	429	10	t	\N
37	e159cae4-8ecd-4d65-bf93-104a76980912	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	6		1166	558	10	t	\N
38	b59b969f-fc02-462f-be24-d6b1ef642f2d	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10680	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
39	ece158db-dc77-406c-9830-a63d6cc9c123	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	6		1166	558	10	t	\N
40	f92cbd00-2544-426f-9dc5-7fd3df709cd1	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5740	10	t	\N
41	e1d1af5c-726b-4900-af4a-07457ba53a29	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	12		1166	558	10	t	\N
42	6eb7d0ec-6f55-46dd-8468-dc1b9ec331c8	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6103	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
43	962a86dd-c7c0-4f21-84dd-c02c59f6bb17	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	2		12000	6103	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
44	6633ceeb-66cc-404e-8c9c-d4b1df211d97	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10680	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
45	3948437a-cf04-44c3-a41b-828fe5de2961	6f27c336-f43b-4639-a440-5dbfa9434ea9	Cerveza Golden	1		4500	3125	10	f	\N
46	4670a26c-d7f7-46d9-9174-cc9e42d841a6	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	2		9000	3939	10	t	\N
47	bf043313-4f07-435d-9b94-cd948d926506	df33e36a-51ce-4188-84a1-b78c448958b8	Burger  Completa	1		7500	3051	10	t	\N
48	94d60b69-68ec-4fc8-bd84-e0f283a66aef	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6103	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
49	cb09444d-06c4-477c-9fdb-605ae193f013	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo	1		15000	6771	10	t	\N
50	cb09444d-06c4-477c-9fdb-605ae193f013	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
51	963fb84d-17e2-4770-a74d-59dacee5a4ea	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5740	10	t	\N
52	822198c9-d01d-4672-b07e-472b55d3e801	c7a2d38d-6501-41e6-a1ed-23da96964462	Pizza Calabresa	1		12000	7385	10	t	\N
53	822198c9-d01d-4672-b07e-472b55d3e801	c415e7c5-f88c-4134-a009-1572b475597a	Pizza Especial	1		14000	7812	10	t	\N
54	5bafd64d-ca53-4a96-a39f-b559a59dd473	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6103	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
55	82ca4b94-b384-4915-ac24-38ceea47f69b	df33e36a-51ce-4188-84a1-b78c448958b8	Burger  Completa	1		7500	3051	10	t	\N
56	a0d69563-38ac-4ad0-83f3-e314ee36bb40	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6103	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
57	cda4e1af-1efe-41cb-b276-eea3b911b9a7	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
58	cda4e1af-1efe-41cb-b276-eea3b911b9a7	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
59	e2cbff0b-cd95-4405-ab48-fafc59a2f76f	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
60	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	2		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
61	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1000	629	10	t	\N
62	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	6		1166	848	10	t	\N
63	a5525f72-f442-481b-b284-13f626418b15	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
64	aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	994bdcc1-f71b-4d56-b789-8e2afc3791a7	Papas porcion chica	1		2500	244	10	t	\N
65	aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
66	ad1a0c1e-c053-4bb0-8a65-db49eef61a7f	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
67	ad1a0c1e-c053-4bb0-8a65-db49eef61a7f	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
68	725fc272-338c-4528-9028-b39124bc3653	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
69	725fc272-338c-4528-9028-b39124bc3653	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
70	db44257a-4652-4ebf-b2c4-cd861c5e0484	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
71	2a74eeb1-ba1f-47a0-9967-56cd88b6f98a	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	12		1000	629	10	t	\N
72	2a74eeb1-ba1f-47a0-9967-56cd88b6f98a	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	2		15000	10860	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
73	0e50894c-5a51-4e54-90d6-b74470bb80f8	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		5000	2275	10	t	\N
74	67360aaf-3ce8-4332-aeae-c17ba74d841f	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
75	67360aaf-3ce8-4332-aeae-c17ba74d841f	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	12		1000	629	10	t	\N
76	328ee2e9-b5ab-40d6-9c04-7234867e41ba	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	2		9000	3939	10	t	\N
184	0a97f7c8-016c-4e82-8ca6-410bf0e171a4	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	2		9000	4939	10	t	\N
77	04cc0a39-e1e6-41df-8597-10c4b7b713e5	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
78	fb43e428-3eab-4093-ab30-ae6d482e890a	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
79	fef93d94-5212-4220-9c0e-100fcbb44757	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
80	1802301d-5904-4e87-8b11-b97aefd3464c	caabb037-f997-42b0-806d-1a1164fb1c32	Pizza Fugazeta	1		10000	5655	10	t	\N
81	1802301d-5904-4e87-8b11-b97aefd3464c	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	2		5000	2517	10	t	\N
82	df4f7c9e-7517-4a21-b3de-db0bd603dbe4	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	2		5000	2517	10	t	\N
83	064a63ce-4aed-438a-b42a-02f841b5b29a	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	3939	10	t	\N
84	6210b15c-c5d3-4bae-af75-1a5f20e19f8b	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
85	452fdd5d-a50e-4253-92d5-16afbebc9d46	43917f96-b967-4c4f-9678-1958394f3757	Burger Comun	1		4500	2431	10	t	\N
86	36c8301e-a3c4-4f9f-9481-446e44e0e957	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo	1		15000	6928	10	t	\N
87	d94c246c-5990-48f9-9208-066ebc3e8e25	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo	1		15000	6928	10	t	\N
88	d94c246c-5990-48f9-9208-066ebc3e8e25	df33e36a-51ce-4188-84a1-b78c448958b8	Burger  Completa	1		7500	3393	10	t	\N
89	d94c246c-5990-48f9-9208-066ebc3e8e25	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	3939	10	t	\N
90	955c93f5-3537-4a98-a28e-7fea732e9214	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
91	17c53375-0592-4140-9ee9-556c6f69aae5	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
92	dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	10	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
93	dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	df33e36a-51ce-4188-84a1-b78c448958b8	Burger  Completa	1		7500	3393	10	t	\N
94	9aac3283-a5ad-4029-8b9d-52fd54314918	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
95	6f954856-a1c2-461a-827a-dd05afffce56	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5830	10	t	\N
96	2b1e31c2-5b0b-4a78-a37c-8570d5a64300	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
97	45fa89b7-ed47-4c23-924f-b690b42ce455	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5830	10	t	\N
98	121df8c6-338c-4ac3-ba11-9f106f96af8a	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5830	10	t	\N
99	b65933bd-2828-46af-91cc-2243f4f51faf	802ebc33-1123-4df5-81cd-42bfb009b28a	Gaseosa Coca Cola	1		4000	3000	10	f	\N
100	d0a493ee-d6d5-48ab-b322-7846eb354798	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5830	10	t	\N
101	c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	2		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
102	8540a30d-7344-44de-b8da-d1b3703c697a	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1000	629	10	t	\N
103	01e17738-4812-4b47-8850-a0d3a1763424	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
104	15e8da6b-a952-4179-8bb1-1077b208d78a	994bdcc1-f71b-4d56-b789-8e2afc3791a7	Papas porcion chica	1		2500	244	10	t	\N
105	15e8da6b-a952-4179-8bb1-1077b208d78a	b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e	Gratinada Extra	1		500	344	3	t	\N
106	8a6cddd4-5f0b-4e30-9fd3-2f074598184d	b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e	Gratinada Extra	1		500	344	3	t	\N
107	8a6cddd4-5f0b-4e30-9fd3-2f074598184d	994bdcc1-f71b-4d56-b789-8e2afc3791a7	Papas porcion chica	1		2500	244	10	t	\N
108	76521f71-7360-4560-a77e-dd8494d397b7	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	2		5000	2517	10	t	\N
109	e4495f64-59d2-48ff-aa66-cb268c1c7e02	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
110	e4495f64-59d2-48ff-aa66-cb268c1c7e02	b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e	Gratinada Extra	1		500	344	3	t	\N
111	9748f6e3-c96d-467c-92b5-7e8051c5d7f0	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
112	e09010d3-f836-404e-8021-95b2b01c045c	61ae9ff9-37a3-47cb-a87a-2bd8a8306f59	Cerveza Bajo Cero	1		4000	2625	10	f	\N
113	e5061624-69b4-4ca7-bf4e-ac97e55c6ad1	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	12		1000	629	10	t	\N
114	e5061624-69b4-4ca7-bf4e-ac97e55c6ad1	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
115	bd4fff78-4fa4-46e3-b372-f94e650b743d	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
116	bd4fff78-4fa4-46e3-b372-f94e650b743d	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	6		1166	848	3	t	\N
117	bd4fff78-4fa4-46e3-b372-f94e650b743d	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1000	629	10	t	\N
118	1ac6e6eb-9d7f-4e60-9b3e-4d1988e0dd98	994bdcc1-f71b-4d56-b789-8e2afc3791a7	Papas porcion chica	1		2500	244	10	t	\N
119	35c8e056-1d46-47dd-9856-c92dc93fe84d	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	2		5000	2517	10	t	\N
120	dfd1db6d-9eff-4f70-8e91-743a27493d9e	802ebc33-1123-4df5-81cd-42bfb009b28a	Gaseosa Coca Cola	1		4000	3000	1	f	\N
121	74559d8f-5bea-448b-955e-f7a365f3635c	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	3		9000	3939	10	t	\N
122	eb3e4fb8-b2af-4a22-ae4b-782849b379e1	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
123	bccd9e8e-0607-444e-be63-914cc665d551	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
124	e477cb5f-6220-4a8f-bb7f-fab47c7301da	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
125	06f4b7fc-a937-48a3-8e17-9854d92fac0b	eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d	Gaseosa Sprite	1		4000	3000	1	f	\N
126	631b673c-532d-4c05-af20-2fd8b0522ed2	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	2		9000	3939	10	t	\N
127	32855c04-4111-45ae-b349-8b03fd8d69b3	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	2		9000	3939	10	t	\N
128	53c85d68-e74d-4cd2-aeb7-31bc8c8103b6	c7a2d38d-6501-41e6-a1ed-23da96964462	Pizza Calabresa	1		12000	7475	10	t	\N
129	0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	802ebc33-1123-4df5-81cd-42bfb009b28a	Gaseosa Coca Cola	1		4000	3000	1	f	\N
130	0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
131	a8125829-6595-4eb9-b6a9-26d3739aa247	6f27c336-f43b-4639-a440-5dbfa9434ea9	Cerveza Golden	1		4500	3125	10	f	\N
132	84d52609-3f10-4757-b186-310fc5275a58	6f27c336-f43b-4639-a440-5dbfa9434ea9	Cerveza Golden	1		4500	3125	10	f	\N
133	7895f1f3-21a8-4677-b1b2-cb97c8d3ed9d	43917f96-b967-4c4f-9678-1958394f3757	Burger Comun	2		4500	2431	10	t	\N
134	a065fa4d-631f-4a06-9b34-6c503b48a73b	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	2		5000	2517	10	t	\N
135	6251fe5c-3a42-4afe-a6df-dcbd0942eaf7	802ebc33-1123-4df5-81cd-42bfb009b28a	Gaseosa Coca Cola	2		4000	3000	1	f	\N
136	6251fe5c-3a42-4afe-a6df-dcbd0942eaf7	6f27c336-f43b-4639-a440-5dbfa9434ea9	Cerveza Golden	2		4500	3125	10	f	\N
137	a61a5c2d-8c53-4c9f-a813-e6d5a1ff9680	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo	1		15000	6928	20	t	\N
138	984f6385-c6d0-4b92-8c9e-b7ba62f01845	6f27c336-f43b-4639-a440-5dbfa9434ea9	Cerveza Golden	2		4500	3125	10	f	\N
139	c8fa324e-7578-4c25-a6bd-468dc872e9a6	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		5000	2517	10	t	\N
140	9e42edb6-1332-4613-aad3-a37fd9e11a01	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	2		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
141	4fad658a-d053-4f79-b3aa-e69674008c67	43917f96-b967-4c4f-9678-1958394f3757	Burger Comun	2		4500	2431	10	t	\N
142	29012bd6-5a86-4b76-a19c-5e8c257fc5cf	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
143	29012bd6-5a86-4b76-a19c-5e8c257fc5cf	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1000	629	10	t	\N
144	b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	df33e36a-51ce-4188-84a1-b78c448958b8	Burger  Completa	1		7500	3393	10	t	\N
145	b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		5000	2517	10	t	\N
146	b60880ca-6408-4bf7-bd39-1f6ba6d07fe2	802ebc33-1123-4df5-81cd-42bfb009b28a	Gaseosa Coca Cola	1		4000	3000	1	f	\N
147	ff973a9f-9e5c-4526-83da-5eff7bd94efd	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		5000	2517	10	t	\N
148	6826efce-30da-40ad-97dd-104e75152c1e	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
149	d5fd97f9-bfb9-47bd-8592-06da415d40a7	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
150	0d25f596-33e1-4f9a-a64b-70c18f8a642f	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
151	72045ccd-4e77-44be-bc37-4b4eb0115143	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
152	72045ccd-4e77-44be-bc37-4b4eb0115143	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	6		1166	848	3	t	\N
153	72045ccd-4e77-44be-bc37-4b4eb0115143	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1000	629	10	t	\N
154	b29b450c-9f8f-4229-add3-974058ff208f	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	2		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
155	2135df51-18e6-4499-8427-3dfcf64c0a1e	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	3939	10	t	\N
156	43f82a76-37c7-43ce-a7d3-2b2e9a6b3cce	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo	1		15000	6928	20	t	\N
157	e237e7c4-eb0e-4b87-88ee-1cbd0879d4a7	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
158	34c58b32-b96a-466b-8ffa-85d65784d2c1	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	12		1000	629	10	t	\N
159	4077ea6e-0804-4f2a-bdfd-5f578684c073	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	3		1166	848	3	t	\N
160	0b08c158-3bdc-432d-9c27-3e92d7854e4f	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	3		5000	2517	10	t	\N
161	0b08c158-3bdc-432d-9c27-3e92d7854e4f	802ebc33-1123-4df5-81cd-42bfb009b28a	Gaseosa Coca Cola	1		4000	3000	1	f	\N
162	7014df08-f643-4ae7-8c83-ec461936ae69	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	6787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
163	ff5c0ade-fdb6-4ba2-b35f-a9ee52c7ce98	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	3939	10	t	\N
164	d8f974eb-03b6-473c-a9e3-55cb3293577f	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
165	29289eca-0f95-4ce5-b9f7-d67b4bcccd8c	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	4939	10	t	\N
166	74f899d7-ed10-450e-a459-352324fa8c33	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
167	17a03d6f-dea4-4afc-9bcc-efab8cc5ff8e	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo carne	4		15000	6928	20	t	\N
168	a1de9e0f-6ec0-4d07-a671-167ee1b46099	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
169	b8d72463-c0a6-4c71-a27b-1218a2336174	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	4939	10	t	\N
170	1494273c-e721-4b77-94de-bf96739572bd	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
171	1494273c-e721-4b77-94de-bf96739572bd	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
172	9a6b1f89-10da-4d38-ad5a-5fd844646cd1	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	4939	10	t	\N
173	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	6		1166	848	3	t	\N
174	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
175	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	fc1ca9da-879c-4e24-bcaf-6beeaa353d52	Empanada de Pollo	6		1000	681	10	t	\N
176	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
177	fd2e45e1-8c1c-4c4b-a7c5-bae28f034acc	0dd915ee-731a-4501-864c-84e94e349a3f	Pizza Muzza	1		10000	5430	15	t	\N
178	44169c15-1246-4da5-aeb9-2d02d999ca8a	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
179	06f5b063-5e60-4752-b75a-b487c3a2f48a	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	4939	10	t	\N
180	27f81893-fd5f-4887-a28d-755ab79af0ae	802ebc33-1123-4df5-81cd-42bfb009b28a	Gaseosa Coca Cola	1		4000	3000	1	f	\N
181	f155fc88-e153-44ce-8a0d-1f9e192a8137	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
182	f155fc88-e153-44ce-8a0d-1f9e192a8137	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	6		1166	848	3	t	\N
185	ad692239-4691-43bd-973a-ec236fcb75e0	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1000	629	10	t	\N
186	ad692239-4691-43bd-973a-ec236fcb75e0	fc1ca9da-879c-4e24-bcaf-6beeaa353d52	Empanada de Pollo	6		1000	681	10	t	\N
187	a785b7bd-7b15-41ec-afc0-7e024318734f	802ebc33-1123-4df5-81cd-42bfb009b28a	Gaseosa Coca Cola	1		4000	3000	1	f	\N
188	792f3d7a-db7d-48d9-be62-54f5a4950a7a	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5830	10	t	\N
189	5b617b83-a026-4355-9e12-9d7adaa81c98	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo carne	1		15000	6928	20	t	\N
190	c8e6283c-11c6-41c7-be5e-076e8576b53e	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1000	629	10	t	\N
191	6097f2cf-7196-4dd5-9613-e62f57634400	0dd915ee-731a-4501-864c-84e94e349a3f	Pizza Muzza	1		10000	5430	15	t	\N
192	cda51249-dad6-46c9-80e2-3452f374d4ab	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo carne	1		15000	6928	20	t	\N
193	62e810b2-36b7-4e44-a0bc-987c90df16b9	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	2		5000	3017	10	t	\N
194	dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo carne	1		15000	6928	20	t	\N
195	dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
196	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		10000	5830	10	t	\N
197	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	6		1166	848	3	t	\N
198	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo carne	1		15000	6928	20	t	\N
199	df2a9d64-a4a4-4e3d-928e-05954d05a44c	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
200	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	0dd915ee-731a-4501-864c-84e94e349a3f	Pizza Muzza	1		10000	5430	15	t	\N
201	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	43917f96-b967-4c4f-9678-1958394f3757	Burger Comun	1		4500	2931	10	t	\N
202	7a1b5766-f8c0-4ab0-90fd-3960e7c8df06	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
203	83b8c717-a654-41f6-b78e-ccbf58cb72df	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
204	c2417df9-4981-44d6-8c8c-855e7a1ccfeb	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	12		1000	629	10	t	\N
205	a9ac46b3-42cc-44d8-896c-2e35c53cd89c	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
206	c71f5917-4a9a-47b6-911d-0e3ab0768dbc	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	2		1500	848	3	t	\N
207	c71f5917-4a9a-47b6-911d-0e3ab0768dbc	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		5000	3017	10	t	\N
208	aaff855f-2af3-4b05-a816-ed80f26e845d	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		5000	3017	10	t	\N
209	eacf5fb1-0445-4613-9185-2313f088a6b1	eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d	Gaseosa Sprite	1		4000	3000	1	f	\N
210	8bc33ab7-81fa-4aa5-8e4e-038974cdddb9	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
211	37639975-4bc8-408b-8e7e-aa69de855731	c415e7c5-f88c-4134-a009-1572b475597a	Pizza Especial	1		14000	7902	10	t	\N
212	853d97ac-c94a-4a73-81ef-d82bd146a48d	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		5000	3017	10	t	\N
213	41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	f84e1177-8dc1-4fd4-a3d2-c9089c4fe1c3	docena carne	1		12000	7542	10	t	[{"id": "7d61921c-9b79-4e80-b200-e1952c6d0a7f", "qty": 12, "name": "Empanada Carne", "kitchen": true}]
214	41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	6		1500	848	3	t	\N
215	8ee424ec-ee8d-404d-854a-cc528a2226b0	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
216	8ee424ec-ee8d-404d-854a-cc528a2226b0	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
217	8ee424ec-ee8d-404d-854a-cc528a2226b0	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
218	7c4baaeb-b233-4b9a-a261-24478ee4d263	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo carne	1		15000	6928	20	t	\N
219	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
220	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	c415e7c5-f88c-4134-a009-1572b475597a	Pizza Especial	1		14000	7902	10	t	\N
221	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
222	7c58fc19-3f86-47e0-a67f-b37ab086c92e	43917f96-b967-4c4f-9678-1958394f3757	Burger Comun	2		4500	2931	10	t	\N
223	7c58fc19-3f86-47e0-a67f-b37ab086c92e	0dd915ee-731a-4501-864c-84e94e349a3f	Pizza Muzza	1		10000	5430	15	t	\N
224	7c58fc19-3f86-47e0-a67f-b37ab086c92e	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
225	167e46fb-77ce-49e1-b1c2-6722dac52b93	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		5000	3017	10	t	\N
226	4233bddc-5e66-4008-8a25-84e02b24d5e3	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
227	b1288ec7-c3a9-4a52-be0a-91bd358a2c0e	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		5000	3017	10	t	\N
228	d636184e-5046-4c1e-b3c9-ac973f8b29b9	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
229	fc19bb61-0b56-4bae-8faa-cdbca8015cce	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
230	5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	0dd915ee-731a-4501-864c-84e94e349a3f	Pizza Muzza	1		10000	5430	15	t	\N
231	5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	2		5000	3017	10	t	\N
232	a39416d9-3bfb-47b9-9afa-c98248d98552	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	2		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
233	a39416d9-3bfb-47b9-9afa-c98248d98552	df33e36a-51ce-4188-84a1-b78c448958b8	Burger  Completa	1		7500	3893	10	t	\N
234	a0f87313-d73d-4998-8e75-43cc2e2ff842	df33e36a-51ce-4188-84a1-b78c448958b8	Burger  Completa	1		7500	3893	10	t	\N
235	a0f87313-d73d-4998-8e75-43cc2e2ff842	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo carne	1		15000	6928	20	t	\N
236	eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	4939	10	t	\N
237	1fa430d4-564e-464c-a9c9-13fb04f8f605	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		15000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
238	1d447fed-a634-4bc1-9700-eeb9e362bced	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
239	ec77a92f-6a2f-415f-9e9f-3752816b6c78	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
240	4a8c1620-823a-4ab5-81cd-7f6ba45c443c	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	2		5000	3017	10	t	\N
241	4a8c1620-823a-4ab5-81cd-7f6ba45c443c	802ebc33-1123-4df5-81cd-42bfb009b28a	Gaseosa Coca Cola	1		4000	3000	1	f	\N
242	2d22f628-2415-4587-813a-94c368eabd34	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	3		1200	629	10	t	\N
243	2d22f628-2415-4587-813a-94c368eabd34	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	Empanada Jamon y Queso	3		1500	848	3	t	\N
244	b10f03d7-6794-425c-8d46-9a8068b26a74	8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	Lomo Completo carne	1		15000	6928	20	t	\N
245	8b68c75e-6abe-4fe7-8e6c-4350f3cb7e43	43917f96-b967-4c4f-9678-1958394f3757	Burger Comun	1		4500	2931	10	t	\N
246	ee93ff63-602c-4b31-b6d2-d3ee5f2e90d7	df33e36a-51ce-4188-84a1-b78c448958b8	Burger  Completa	1		7500	3893	10	t	\N
247	485da9a6-9716-4746-a0f5-f576e557bfd4	6172e63f-b189-4004-97d3-25b4e5377961	2 sandwich de mila	1		15000	7355	10	t	[{"id": "87f3696e-0486-491d-a100-2699af30db74", "qty": 2, "name": "Sandwich de Mila", "kitchen": true}]
248	e58195d6-2ad2-491b-8655-5987ffe25547	f785d326-8e0b-4b3d-b959-0cf9f54a74df	Promo 2 completas	1		12000	7787	10	t	[{"id": "df33e36a-51ce-4188-84a1-b78c448958b8", "qty": 2, "name": "Burger  Completa", "kitchen": true}]
249	ceb68af2-bddc-4ed0-b4a1-d766224c2a41	1906d2a4-30ec-453a-b296-2c70a32f6a5f	docena de pollo	1		12000	8172	10	t	[{"id": "fc1ca9da-879c-4e24-bcaf-6beeaa353d52", "qty": 12, "name": "Empanada de Pollo", "kitchen": true}]
250	ceb68af2-bddc-4ed0-b4a1-d766224c2a41	994bdcc1-f71b-4d56-b789-8e2afc3791a7	Papas porcion chica	1		2500	244	10	t	\N
251	76037859-fd7c-47ab-8ed7-8e01fd7ea015	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		9000	4939	10	t	\N
252	c0dfafa1-4434-45f2-b54b-78cb82324d01	87f3696e-0486-491d-a100-2699af30db74	Sandwich de Mila	1		10000	3678	10	t	\N
253	407a91bd-2029-4373-ae60-e074b73d19b3	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		10000	4939	10	t	\N
254	8a55af92-834d-4a75-afa2-f643690b7670	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		18000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
255	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	63b22202-bab9-4fd3-b49d-fd6c77dba6ba	Promo 2 comun cheddar	1		10000	6034	10	t	[{"id": "ffe57230-f715-48a8-8ba9-e60892ca79e8", "qty": 2, "name": "Burger cheddar comun", "kitchen": true}]
256	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
257	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	43917f96-b967-4c4f-9678-1958394f3757	Burger Comun	1		5000	2931	10	t	\N
258	ae390769-86d3-4529-9bf4-acee2f6d7703	63b22202-bab9-4fd3-b49d-fd6c77dba6ba	Promo 2 comun cheddar	1		10000	6034	10	t	[{"id": "ffe57230-f715-48a8-8ba9-e60892ca79e8", "qty": 2, "name": "Burger cheddar comun", "kitchen": true}]
259	ba14054f-f94a-48a1-9ddd-79735c84cd9c	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		18000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
260	32df829c-fe5b-4d5b-8ce2-a4d528a828e2	b351b284-9874-47a9-8805-451b10dc74bb	Pizza Napolitana	1		13000	5830	10	t	\N
261	32df829c-fe5b-4d5b-8ce2-a4d528a828e2	7d61921c-9b79-4e80-b200-e1952c6d0a7f	Empanada Carne	6		1250	629	10	t	\N
262	b9235a99-026b-4071-8528-4ef16ed3ec99	b3545d8f-f3f4-4bfa-839a-f1205f17ddac	Promo 2 muzza	1		18000	10860	15	t	[{"id": "0dd915ee-731a-4501-864c-84e94e349a3f", "qty": 2, "name": "Pizza Muzza", "kitchen": true}]
263	b9235a99-026b-4071-8528-4ef16ed3ec99	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	2		3000	289	10	t	\N
264	9bcde44d-916d-4e91-9174-eb92706ffc39	a47560d1-f194-413a-8594-6189e8592238	2 Lomo de Pollo	1		15000	8255	10	t	[{"id": "21ffda7b-de23-4e69-ad45-daff5d44050e", "qty": 2, "name": "Lomo completo Pollo", "kitchen": true}]
265	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	43917f96-b967-4c4f-9678-1958394f3757	Burger Comun	1		5000	2931	10	t	\N
266	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	ffe57230-f715-48a8-8ba9-e60892ca79e8	Burger cheddar comun	1		6000	3017	10	t	\N
267	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	Papa Porcion Grande	1		3000	289	10	t	\N
268	1a2611af-29cd-4481-83b5-b20562e3821a	6172e63f-b189-4004-97d3-25b4e5377961	2 sandwich de mila	1		15000	7355	10	t	[{"id": "87f3696e-0486-491d-a100-2699af30db74", "qty": 2, "name": "Sandwich de Mila", "kitchen": true}]
269	22ce989b-aeb7-4609-834d-533cae1d5a4d	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	Burger Doble Bacon Cheddar	1		10000	4939	10	t	\N
270	39a360f3-0077-4dde-a09f-a55e34025c14	df33e36a-51ce-4188-84a1-b78c448958b8	Burger  Completa	1		8500	3893	10	t	\N
\.


--
-- Data for Name: orders; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.orders (id, shift_id, business_day, number, created_at, created_by, status, pay_status, target_ms, started_at, ready_at, delivered_at, total, cost, cancelled_at, cancel_reason, skip_kitchen, customer_name, delivery) FROM stdin;
c58e3360-54f4-4611-9f7e-2fa6de72a527	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	1	2026-12-03 21:34:00.646265-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pagado	600000	2026-12-04 20:09:42.764271-03	2026-12-04 20:09:44.729836-03	\N	4500	3125	2026-12-04 20:09:51.80585-03	Cargado por error	f		f
270e82f5-f207-4522-a4d2-8393e4be1e1a	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	2	2026-12-04 20:01:33.24203-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pendiente	600000	2026-12-04 20:09:50.867322-03	\N	\N	31000	22214	2026-12-04 20:26:58.223819-03	Cargado por error	f		f
e7244c43-492b-4575-9480-60734e1467ed	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	18	2026-12-04 23:35:52.529394-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 23:36:27.518979-03	2026-12-04 23:49:31.117703-03	2026-12-05 00:33:51.097609-03	12000	11534	\N	\N	f		f
4433879f-121e-48b8-b992-ba8daf7deb72	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	19	2026-12-05 00:17:55.606994-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-05 00:34:42.913199-03	2026-12-05 00:34:44.326535-03	6000	5767	\N	\N	t		f
4f6e0118-d074-4f34-8dfa-1556ca381547	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	20	2026-12-05 01:13:09.895098-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-05 01:13:09.895098-03	2026-12-05 01:13:09.895098-03	4000	3000	\N	\N	f		f
145e7f9f-6748-4af2-8c4c-4001b1df3625	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	21	2026-12-05 01:16:08.528757-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-05 01:16:08.528757-03	2026-12-05 01:16:10.730139-03	6000	5767	\N	\N	t		f
8e2c8dfb-255a-4df5-ba9f-2ec449d42f6e	ec39ea1d-1e18-460c-9e3b-02929aa6e2cc	2026-12-05	1	2026-12-05 04:18:19.584183-03	3e48deac-9672-4089-8718-47eedb8b61fb	nuevo	pagado	600000	\N	\N	\N	10000	5640	\N	\N	f		f
82529d94-7ec5-4986-96c1-b858b792466b	8cae306e-979b-4278-bc79-1d282ecd67f3	2026-12-05	2	2026-12-05 04:45:44.205581-03	3e48deac-9672-4089-8718-47eedb8b61fb	nuevo	pagado	600000	\N	\N	\N	15000	6721	\N	\N	f		f
e159cae4-8ecd-4d65-bf93-104a76980912	92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	3	2026-12-05 21:04:30.661235-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-05 21:05:55.547553-03	2026-12-05 21:26:20.897794-03	2026-12-05 22:05:06.310004-03	49996	24536	\N	\N	f		f
6163d05e-e570-4fd0-907c-9295930a7556	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	3	2026-12-04 20:27:26.803326-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 20:32:09.146085-03	2026-12-04 20:35:23.81198-03	2026-12-04 21:34:13.862815-03	26000	22214	\N	\N	f		f
23de0585-8964-49ed-9b55-97e3a68e6fe3	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	5	2026-12-04 20:47:50.591301-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 20:49:50.88282-03	2026-12-04 21:08:03.353338-03	2026-12-04 21:34:26.936443-03	5000	3439	\N	\N	f		f
e1d1af5c-726b-4900-af4a-07457ba53a29	92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	7	2026-12-05 22:52:10.541208-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-05 22:53:12.407428-03	2026-12-05 23:04:21.789389-03	2026-12-05 23:07:07.612872-03	13992	6696	\N	\N	f		f
1549433e-8fe8-40c0-a6ff-a8968a274c89	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	6	2026-12-04 20:58:46.489141-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 21:04:05.416534-03	2026-12-04 21:19:10.818627-03	2026-12-04 21:57:42.757956-03	21000	16084	\N	\N	f		f
ece158db-dc77-406c-9830-a63d6cc9c123	92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	5	2026-12-05 22:09:45.329267-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-05 22:10:40.258059-03	2026-12-05 22:24:14.628971-03	2026-12-05 22:25:47.488856-03	6996	3348	\N	\N	f		f
c7ce1da2-07f1-42a7-87c2-fce20c81bcee	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	4	2026-12-04 20:47:47.617449-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 20:49:44.141757-03	2026-12-04 20:57:31.396024-03	2026-12-04 21:58:08.795675-03	5000	3439	\N	\N	f		f
b59b969f-fc02-462f-be24-d6b1ef642f2d	92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	4	2026-12-05 22:05:14.80168-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-05 22:05:52.879492-03	2026-12-05 22:18:28.748105-03	2026-12-05 22:26:15.333872-03	15000	10680	\N	\N	f		f
275b52e4-6afe-4682-9dbe-56c987082593	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	8	2026-12-04 21:41:45.774462-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 21:46:15.994037-03	2026-12-04 22:01:01.870007-03	2026-12-04 22:08:30.175825-03	6000	5767	\N	\N	f		f
f92cbd00-2544-426f-9dc5-7fd3df709cd1	92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	6	2026-12-05 22:29:13.650301-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-05 22:31:50.172378-03	2026-12-05 22:39:15.521606-03	2026-12-05 22:51:59.790287-03	10000	5740	\N	\N	f		f
bf043313-4f07-435d-9b94-cd948d926506	418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	2	2026-12-06 21:54:38.965583-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-06 21:54:45.592771-03	2026-12-06 22:01:57.64182-03	2026-12-06 22:28:22.072836-03	7500	3051	\N	\N	f		f
6eb7d0ec-6f55-46dd-8468-dc1b9ec331c8	92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	8	2026-12-05 23:29:19.146703-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-05 23:30:20.017546-03	2026-12-05 23:40:35.098622-03	2026-12-06 00:09:51.994426-03	12000	6103	\N	\N	f		f
61dde5b6-5117-43fb-8156-ab025e7210a0	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	7	2026-12-04 21:31:31.888334-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 21:32:25.533767-03	2026-12-04 21:55:02.820591-03	2026-12-04 22:15:16.32812-03	12000	11534	\N	\N	f		f
d7888068-dea1-4a31-afc7-850cd4d1aacb	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	9	2026-12-04 21:55:23.960689-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 21:56:40.259028-03	2026-12-04 22:13:10.637466-03	2026-12-04 22:20:33.868639-03	13000	11107	\N	\N	f		f
db5d260b-fa5a-42b3-b6c8-51403ae429cd	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	13	2026-12-04 22:23:47.548395-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pendiente	600000	\N	\N	\N	12000	11534	2026-12-04 22:24:26.338415-03	Cargado por error	f		f
962a86dd-c7c0-4f21-84dd-c02c59f6bb17	92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	9	2026-12-06 00:19:11.369291-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-06 00:21:05.00524-03	2026-12-06 00:30:51.09502-03	2026-12-06 00:31:52.341837-03	24000	12206	\N	\N	f		f
d41f198c-fce2-4ac6-adee-c791989fd7bb	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	10	2026-12-04 22:02:24.346492-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 22:12:16.568771-03	2026-12-04 22:39:18.350302-03	2026-12-04 22:41:19.913947-03	20000	10160	\N	\N	f		f
f46f4ba8-2686-4821-8d28-103f68f3054e	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	12	2026-12-04 22:12:11.026551-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 22:14:17.242314-03	2026-12-04 22:43:38.570239-03	2026-12-04 22:44:38.686128-03	24000	10296	\N	\N	f		f
3948437a-cf04-44c3-a41b-828fe5de2961	92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	11	2026-12-06 01:20:41.340091-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-06 01:20:41.340091-03	2026-12-06 01:20:41.340091-03	4500	3125	\N	\N	f		f
4670a26c-d7f7-46d9-9174-cc9e42d841a6	418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	1	2026-12-06 21:29:10.55973-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-06 21:29:51.983417-03	2026-12-06 21:42:46.04258-03	2026-12-06 21:50:12.271266-03	18000	7878	\N	\N	f		f
548e6d9a-eb2a-4454-810e-db0b824a7f26	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	14	2026-12-04 22:24:35.042604-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 22:26:30.178384-03	2026-12-04 22:35:29.192732-03	2026-12-04 22:52:06.263177-03	6000	5767	\N	\N	f		f
6b745301-5d14-438a-8c35-e4ce52ebff05	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	11	2026-12-04 22:03:24.120675-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 22:12:17.671038-03	2026-12-04 22:38:00.098495-03	2026-12-04 22:52:12.319964-03	6000	5767	\N	\N	f		f
f46f887a-bfd8-42e0-9996-142476588aac	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	15	2026-12-04 22:25:37.438308-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 22:30:48.551398-03	2026-12-04 22:51:54.277948-03	2026-12-04 22:58:00.441347-03	12000	8779	\N	\N	f		f
6633ceeb-66cc-404e-8c9c-d4b1df211d97	92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	10	2026-12-06 00:48:54.269753-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-06 00:50:01.215554-03	2026-12-06 01:03:44.873004-03	2026-12-06 01:20:55.633999-03	15000	10680	\N	\N	f		f
dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	16	2026-12-04 22:38:57.066278-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 22:46:44.064933-03	2026-12-04 23:05:15.331323-03	2026-12-04 23:09:16.816527-03	18000	14546	\N	\N	f		f
998dc45c-bc70-492c-9105-fd5bd4f04f68	e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	17	2026-12-04 23:05:01.349291-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-04 23:10:03.027389-03	2026-12-04 23:25:41.208242-03	2026-12-04 23:33:24.173779-03	21000	16084	\N	\N	f		f
94d60b69-68ec-4fc8-bd84-e0f283a66aef	418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	3	2026-12-06 22:00:29.640897-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-06 22:01:00.696711-03	2026-12-06 22:14:10.338826-03	2026-12-06 22:28:19.68526-03	12000	6103	\N	\N	f		f
822198c9-d01d-4672-b07e-472b55d3e801	418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	6	2026-12-06 23:14:38.682895-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-06 23:19:36.488919-03	2026-12-06 23:35:37.816277-03	2026-12-06 23:58:22.338321-03	26000	15197	\N	\N	f		f
cb09444d-06c4-477c-9fdb-605ae193f013	418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	4	2026-12-06 22:15:26.575024-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-06 22:15:56.284691-03	2026-12-06 22:25:07.589365-03	2026-12-06 23:15:55.491998-03	18000	7060	\N	\N	f		f
5bafd64d-ca53-4a96-a39f-b559a59dd473	418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	7	2026-12-06 23:41:43.598325-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-06 23:43:40.538876-03	2026-12-06 23:48:32.741475-03	2026-12-07 00:05:29.779571-03	12000	6103	\N	\N	f		f
963fb84d-17e2-4770-a74d-59dacee5a4ea	418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	5	2026-12-06 23:13:00.671247-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-06 23:14:18.04158-03	2026-12-06 23:23:01.191454-03	2026-12-07 00:30:36.063373-03	10000	5740	\N	\N	f		f
a0d69563-38ac-4ad0-83f3-e314ee36bb40	418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	9	2026-12-07 00:55:08.867672-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-07 00:55:18.83498-03	2026-12-07 00:56:42.978961-03	2026-12-07 01:12:35.11165-03	12000	6103	\N	\N	f		f
82ca4b94-b384-4915-ac24-38ceea47f69b	418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	8	2026-12-07 00:44:57.907108-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-07 00:46:59.100168-03	2026-12-07 00:57:51.039586-03	2026-12-07 01:12:35.685349-03	7500	3051	\N	\N	f		f
cda4e1af-1efe-41cb-b276-eea3b911b9a7	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	1	2026-12-07 20:59:27.615336-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-07 21:06:39.647552-03	2026-12-07 21:19:26.430777-03	2026-12-07 21:34:08.038652-03	27000	17647	\N	\N	f		f
e2cbff0b-cd95-4405-ab48-fafc59a2f76f	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	2	2026-12-07 21:11:03.300225-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-07 21:19:27.376499-03	2026-12-07 21:38:29.682067-03	2026-12-07 21:42:33.229828-03	12000	6787	\N	\N	f		f
cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	3	2026-12-07 21:27:15.190789-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-07 21:38:44.263845-03	2026-12-07 21:52:17.875228-03	2026-12-07 22:07:22.792972-03	36996	22436	\N	\N	f		f
a5525f72-f442-481b-b284-13f626418b15	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	4	2026-12-07 21:47:28.176898-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-07 21:52:18.91052-03	2026-12-07 22:02:06.940683-03	2026-12-07 22:30:41.080854-03	15000	10860	\N	\N	f		f
aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	5	2026-12-07 22:06:53.630438-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-07 22:11:48.365088-03	2026-12-07 22:14:22.910247-03	2026-12-07 22:31:12.958535-03	5500	533	\N	\N	f		f
ad1a0c1e-c053-4bb0-8a65-db49eef61a7f	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	6	2026-12-07 22:38:16.108992-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pendiente	600000	\N	\N	\N	15000	7076	2026-12-07 22:38:28.283471-03	Cargado por error	f		f
725fc272-338c-4528-9028-b39124bc3653	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	7	2026-12-07 22:38:40.665145-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-07 22:38:47.24215-03	2026-12-07 22:51:01.008707-03	2026-12-07 22:55:21.837557-03	18000	11149	\N	\N	f		f
db44257a-4652-4ebf-b2c4-cd861c5e0484	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	8	2026-12-07 22:44:07.855618-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-07 22:44:18.875387-03	2026-12-07 22:57:02.165502-03	2026-12-07 23:07:22.114569-03	15000	10860	\N	\N	f		f
2a74eeb1-ba1f-47a0-9967-56cd88b6f98a	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	9	2026-12-08 00:00:48.325578-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pendiente	600000	2026-12-08 00:01:25.244338-03	2026-12-08 00:29:09.906304-03	\N	42000	29268	2026-12-08 00:45:07.897973-03	Cargado por error	f		f
328ee2e9-b5ab-40d6-9c04-7234867e41ba	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	12	2026-12-08 00:54:08.272372-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-08 00:54:15.609295-03	2026-12-08 01:01:55.816471-03	2026-12-08 01:08:04.574364-03	18000	7878	\N	\N	f		f
67360aaf-3ce8-4332-aeae-c17ba74d841f	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	11	2026-12-08 00:45:43.384211-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-08 00:45:52.159131-03	2026-12-08 00:45:53.393726-03	27000	18408	\N	\N	t		f
0e50894c-5a51-4e54-90d6-b74470bb80f8	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	10	2026-12-08 00:42:02.833388-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-08 00:42:40.549753-03	2026-12-08 00:53:52.993765-03	2026-12-08 00:53:55.163423-03	5000	2275	\N	\N	f		f
fb43e428-3eab-4093-ab30-ae6d482e890a	9914558b-e169-403c-a286-d5126e8f02bd	2026-12-08	1	2026-12-08 21:36:15.870703-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-08 21:36:48.067608-03	2026-12-08 21:43:39.903093-03	2026-12-08 21:53:28.571994-03	12000	6787	\N	\N	f		f
955c93f5-3537-4a98-a28e-7fea732e9214	2372f475-cb01-420a-8e6e-2b00146f280a	2026-12-09	3	2026-12-09 22:10:44.591704-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 22:13:32.068302-03	2026-12-09 22:13:33.447837-03	2026-12-09 22:56:52.038683-03	15000	10860	\N	\N	f		f
04cc0a39-e1e6-41df-8597-10c4b7b713e5	2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	13	2026-12-08 01:04:42.457689-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-08 01:04:44.035959-03	2026-12-08 01:04:44.979856-03	2026-12-08 01:04:57.151078-03	15000	10860	\N	\N	f		f
fef93d94-5212-4220-9c0e-100fcbb44757	9914558b-e169-403c-a286-d5126e8f02bd	2026-12-08	2	2026-12-08 21:55:00.031115-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-08 21:55:04.733375-03	2026-12-08 21:58:47.23435-03	2026-12-08 22:18:53.136528-03	3000	289	\N	\N	f		f
17c53375-0592-4140-9ee9-556c6f69aae5	2372f475-cb01-420a-8e6e-2b00146f280a	2026-12-09	4	2026-12-09 22:19:18.282422-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 22:28:50.991626-03	2026-12-09 22:28:52.566194-03	2026-12-09 22:56:52.762088-03	3000	289	\N	\N	f		f
1802301d-5904-4e87-8b11-b97aefd3464c	9914558b-e169-403c-a286-d5126e8f02bd	2026-12-08	3	2026-12-08 22:09:46.009763-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-08 22:10:02.658307-03	2026-12-08 22:19:23.277836-03	2026-12-08 22:37:32.000751-03	20000	10689	\N	\N	f		f
df4f7c9e-7517-4a21-b3de-db0bd603dbe4	9914558b-e169-403c-a286-d5126e8f02bd	2026-12-08	4	2026-12-08 22:48:01.778352-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-08 22:48:16.854018-03	2026-12-08 22:54:39.803675-03	2026-12-08 23:12:57.957159-03	10000	5034	\N	\N	f		f
dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	2372f475-cb01-420a-8e6e-2b00146f280a	2026-12-09	5	2026-12-09 22:25:35.992456-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 22:28:55.325769-03	2026-12-09 22:45:10.144601-03	2026-12-09 22:56:58.321477-03	22500	14253	\N	\N	f		f
9aac3283-a5ad-4029-8b9d-52fd54314918	2372f475-cb01-420a-8e6e-2b00146f280a	2026-12-09	6	2026-12-09 22:33:44.570178-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 22:36:33.518495-03	2026-12-09 22:45:16.739197-03	2026-12-09 22:57:21.446498-03	12000	6787	\N	\N	f		f
6f954856-a1c2-461a-827a-dd05afffce56	2372f475-cb01-420a-8e6e-2b00146f280a	2026-12-09	7	2026-12-09 22:44:34.109854-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 22:52:12.333744-03	2026-12-09 22:52:13.217-03	2026-12-09 23:06:36.626658-03	10000	5830	\N	\N	f		f
064a63ce-4aed-438a-b42a-02f841b5b29a	9914558b-e169-403c-a286-d5126e8f02bd	2026-12-08	5	2026-12-09 00:21:06.674505-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 00:22:04.34507-03	2026-12-09 00:28:32.323935-03	2026-12-09 00:39:09.94413-03	9000	3939	\N	\N	f		f
6210b15c-c5d3-4bae-af75-1a5f20e19f8b	9914558b-e169-403c-a286-d5126e8f02bd	2026-12-08	6	2026-12-09 00:29:18.432801-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 00:29:55.629988-03	2026-12-09 00:32:39.975301-03	2026-12-09 00:45:08.760919-03	12000	6787	\N	\N	f		f
452fdd5d-a50e-4253-92d5-16afbebc9d46	9914558b-e169-403c-a286-d5126e8f02bd	2026-12-08	7	2026-12-09 00:29:26.626491-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 00:29:55.038783-03	2026-12-09 00:32:41.219028-03	2026-12-09 00:45:09.949557-03	4500	2431	\N	\N	f		f
d94c246c-5990-48f9-9208-066ebc3e8e25	2372f475-cb01-420a-8e6e-2b00146f280a	2026-12-09	2	2026-12-09 22:09:34.693239-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 22:09:45.941234-03	2026-12-09 22:16:40.525192-03	2026-12-09 22:18:59.522116-03	31500	14260	\N	\N	f		f
2b1e31c2-5b0b-4a78-a37c-8570d5a64300	2372f475-cb01-420a-8e6e-2b00146f280a	2026-12-09	8	2026-12-09 22:45:44.096479-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 22:52:14.336552-03	2026-12-09 22:52:15.351713-03	2026-12-09 23:07:41.602538-03	12000	6787	\N	\N	f		f
36c8301e-a3c4-4f9f-9481-446e44e0e957	2372f475-cb01-420a-8e6e-2b00146f280a	2026-12-09	1	2026-12-09 21:45:55.498623-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-09 21:46:39.542834-03	2026-12-09 21:50:52.672083-03	2026-12-09 22:19:12.149555-03	15000	6928	\N	\N	f		f
8a6cddd4-5f0b-4e30-9fd3-2f074598184d	135ee06b-f817-493c-993f-cbaa5bcbfe4c	2026-12-10	9	2026-12-10 23:50:14.620124-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	entregado	pagado	600000	2026-12-10 23:50:15.740153-03	2026-12-10 23:50:16.600199-03	2026-12-11 00:00:05.266816-03	3000	588	\N	\N	f	Gise	f
b65933bd-2828-46af-91cc-2243f4f51faf	1f84021b-df48-4c76-b634-966983d14209	2026-12-10	3	2026-12-10 01:29:03.024114-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	entregado	pagado	600000	\N	2026-12-10 01:29:03.024114-03	2026-12-10 01:29:03.024114-03	4000	3000	\N	\N	f		f
45fa89b7-ed47-4c23-924f-b690b42ce455	1f84021b-df48-4c76-b634-966983d14209	2026-12-10	1	2026-12-10 01:24:30.097734-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	entregado	pagado	600000	2026-12-10 01:24:32.260831-03	2026-12-10 01:24:33.159822-03	2026-12-10 01:48:53.380674-03	10000	5830	\N	\N	f		f
121df8c6-338c-4ac3-ba11-9f106f96af8a	1f84021b-df48-4c76-b634-966983d14209	2026-12-10	2	2026-12-10 01:25:59.575201-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	entregado	pagado	600000	2026-12-10 01:26:17.580382-03	2026-12-10 01:26:18.676811-03	2026-12-10 02:00:41.708841-03	10000	5830	\N	\N	f	Grimm	f
d0a493ee-d6d5-48ab-b322-7846eb354798	1f84021b-df48-4c76-b634-966983d14209	2026-12-10	4	2026-12-10 01:47:01.505399-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	entregado	pagado	600000	2026-12-10 01:48:43.225953-03	2026-12-10 01:48:44.113007-03	2026-12-10 02:00:42.267112-03	10000	5830	\N	\N	f	Grimm	f
76521f71-7360-4560-a77e-dd8494d397b7	135ee06b-f817-493c-993f-cbaa5bcbfe4c	2026-12-10	10	2026-12-11 00:21:31.910081-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	entregado	pagado	600000	2026-12-11 00:22:06.319733-03	2026-12-11 00:22:09.461125-03	2026-12-11 00:44:17.130225-03	10000	5034	\N	\N	f	Emi	f
c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	43a2d75c-06ac-49d5-b4c4-e89bd306c948	2026-12-10	5	2026-12-10 21:48:35.328968-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-10 21:48:57.471482-03	2026-12-10 21:52:31.255038-03	2026-12-10 22:10:12.654648-03	24000	13574	\N	\N	f		f
8540a30d-7344-44de-b8da-d1b3703c697a	43a2d75c-06ac-49d5-b4c4-e89bd306c948	2026-12-10	6	2026-12-10 21:57:24.520446-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-10 21:59:02.267226-03	2026-12-10 22:07:59.253874-03	2026-12-10 22:15:46.722867-03	6000	3774	\N	\N	f		f
e4495f64-59d2-48ff-aa66-cb268c1c7e02	135ee06b-f817-493c-993f-cbaa5bcbfe4c	2026-12-10	11	2026-12-11 00:39:52.731551-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	entregado	pagado	600000	2026-12-11 00:46:16.678604-03	2026-12-11 00:46:20.927942-03	2026-12-11 00:55:08.343347-03	3500	633	\N	\N	f	Grimm	f
01e17738-4812-4b47-8850-a0d3a1763424	43a2d75c-06ac-49d5-b4c4-e89bd306c948	2026-12-10	7	2026-12-10 23:12:57.411282-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-10 23:14:11.99888-03	2026-12-10 23:14:12.879611-03	2026-12-10 23:17:34.204388-03	12000	6787	\N	\N	f		f
15e8da6b-a952-4179-8bb1-1077b208d78a	135ee06b-f817-493c-993f-cbaa5bcbfe4c	2026-12-10	8	2026-12-10 23:48:34.212456-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	cancelado	pagado	600000	\N	\N	\N	3000	588	2026-12-10 23:50:06.720475-03	Cargado por error	f	Gise	f
74559d8f-5bea-448b-955e-f7a365f3635c	5f7fd083-0ac2-4966-8da4-9a96319c3db2	2026-12-12	3	2026-12-12 22:01:10.757238-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-12 22:02:11.967359-03	2026-12-12 22:10:33.476164-03	2026-12-12 22:25:23.054021-03	27000	11817	\N	\N	f		f
9748f6e3-c96d-467c-92b5-7e8051c5d7f0	b4f3db2a-fdc1-4083-af19-c4096c8bff83	2026-12-11	1	2026-12-11 21:41:04.5233-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-11 21:41:56.916255-03	2026-12-11 21:41:57.802813-03	2026-12-11 21:48:22.228085-03	3000	289	\N	\N	f		f
e09010d3-f836-404e-8021-95b2b01c045c	b4f3db2a-fdc1-4083-af19-c4096c8bff83	2026-12-11	2	2026-12-11 22:13:15.385177-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-11 22:13:15.385177-03	2026-12-11 22:13:15.385177-03	4000	2625	\N	\N	f		f
e5061624-69b4-4ca7-bf4e-ac97e55c6ad1	b4f3db2a-fdc1-4083-af19-c4096c8bff83	2026-12-11	3	2026-12-11 23:07:06.393833-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pendiente	600000	2026-12-11 23:07:24.422772-03	\N	\N	24000	14335	2026-12-11 23:07:55.378065-03	Cargado por error	f		f
1ac6e6eb-9d7f-4e60-9b3e-4d1988e0dd98	b4f3db2a-fdc1-4083-af19-c4096c8bff83	2026-12-11	5	2026-12-11 23:09:31.097705-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-11 23:09:34.992728-03	2026-12-11 23:18:01.709308-03	2026-12-11 23:27:54.693527-03	2500	244	\N	\N	f		f
bd4fff78-4fa4-46e3-b372-f94e650b743d	b4f3db2a-fdc1-4083-af19-c4096c8bff83	2026-12-11	4	2026-12-11 23:08:30.818754-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-11 23:08:35.955701-03	2026-12-11 23:18:04.956343-03	2026-12-11 23:27:55.7599-03	24996	15649	\N	\N	f		f
bccd9e8e-0607-444e-be63-914cc665d551	5f7fd083-0ac2-4966-8da4-9a96319c3db2	2026-12-12	5	2026-12-12 22:37:35.764229-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-12 22:37:54.020644-03	2026-12-12 22:53:21.931953-03	2026-12-12 23:00:25.102942-03	12000	6787	\N	\N	f		f
35c8e056-1d46-47dd-9856-c92dc93fe84d	5f7fd083-0ac2-4966-8da4-9a96319c3db2	2026-12-12	1	2026-12-12 21:35:31.605863-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-12 21:35:42.947702-03	2026-12-12 21:45:10.084199-03	2026-12-12 22:02:25.015248-03	10000	5034	\N	\N	f		f
dfd1db6d-9eff-4f70-8e91-743a27493d9e	5f7fd083-0ac2-4966-8da4-9a96319c3db2	2026-12-12	2	2026-12-12 21:39:29.348234-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-12 21:39:29.348234-03	2026-12-12 22:02:26.196698-03	4000	3000	\N	\N	f		f
eb3e4fb8-b2af-4a22-ae4b-782849b379e1	5f7fd083-0ac2-4966-8da4-9a96319c3db2	2026-12-12	4	2026-12-12 22:11:18.456645-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-12 22:11:35.782397-03	2026-12-12 22:21:24.363346-03	2026-12-12 22:32:45.531081-03	12000	6787	\N	\N	f		f
e477cb5f-6220-4a8f-bb7f-fab47c7301da	5f7fd083-0ac2-4966-8da4-9a96319c3db2	2026-12-12	6	2026-12-12 22:44:18.949001-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-12 22:48:24.947913-03	2026-12-12 22:53:23.705838-03	2026-12-12 23:00:31.226551-03	12000	6787	\N	\N	f		f
06f4b7fc-a937-48a3-8e17-9854d92fac0b	5f7fd083-0ac2-4966-8da4-9a96319c3db2	2026-12-12	7	2026-12-12 23:29:15.99149-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-12 23:29:15.99149-03	2026-12-12 23:29:15.99149-03	4000	3000	\N	\N	f		f
631b673c-532d-4c05-af20-2fd8b0522ed2	54833be7-59e6-4354-a95d-e792a109818d	2026-12-13	1	2026-12-13 20:38:50.718575-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-13 20:39:12.433719-03	2026-12-13 20:45:41.704191-03	2026-12-13 21:02:02.641286-03	18000	7878	\N	\N	f		f
32855c04-4111-45ae-b349-8b03fd8d69b3	54833be7-59e6-4354-a95d-e792a109818d	2026-12-13	2	2026-12-13 21:11:17.297624-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-13 21:11:44.169531-03	2026-12-13 21:30:46.195979-03	2026-12-13 22:08:55.216377-03	18000	7878	\N	\N	f		f
84d52609-3f10-4757-b186-310fc5275a58	54833be7-59e6-4354-a95d-e792a109818d	2026-12-13	6	2026-12-13 22:48:38.697022-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-13 22:48:38.697022-03	2026-12-13 22:48:38.697022-03	4500	3125	\N	\N	f		f
a8125829-6595-4eb9-b6a9-26d3739aa247	54833be7-59e6-4354-a95d-e792a109818d	2026-12-13	5	2026-12-13 22:43:49.043741-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-13 22:43:49.043741-03	2026-12-13 22:43:49.043741-03	4500	3125	\N	\N	f		f
53c85d68-e74d-4cd2-aeb7-31bc8c8103b6	54833be7-59e6-4354-a95d-e792a109818d	2026-12-13	3	2026-12-13 21:42:22.348271-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-13 21:42:25.767075-03	2026-12-13 21:45:40.924202-03	2026-12-13 22:43:53.107727-03	12000	7475	\N	\N	f		f
0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	54833be7-59e6-4354-a95d-e792a109818d	2026-12-13	4	2026-12-13 22:28:24.506991-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-13 22:29:33.559675-03	2026-12-13 22:40:35.705883-03	2026-12-13 22:49:03.661226-03	19000	13860	\N	\N	f		f
7895f1f3-21a8-4677-b1b2-cb97c8d3ed9d	54833be7-59e6-4354-a95d-e792a109818d	2026-12-13	7	2026-12-13 22:57:25.616235-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pendiente	600000	2026-12-13 22:58:20.359995-03	2026-12-13 23:11:56.57893-03	\N	9000	4862	2026-12-13 23:13:30.345533-03	Cargado por error	f		f
a065fa4d-631f-4a06-9b34-6c503b48a73b	54833be7-59e6-4354-a95d-e792a109818d	2026-12-13	8	2026-12-13 23:13:45.412254-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-13 23:13:49.397906-03	2026-12-13 23:13:51.895227-03	10000	5034	\N	\N	t		f
6251fe5c-3a42-4afe-a6df-dcbd0942eaf7	0eef58a6-7753-4966-a4ed-83ba969a11ce	2026-12-14	1	2026-12-14 20:08:31.883746-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	600000	\N	2026-12-14 20:08:31.883746-03	2026-12-14 20:08:31.883746-03	17000	12250	\N	\N	f		f
a61a5c2d-8c53-4c9f-a813-e6d5a1ff9680	0eef58a6-7753-4966-a4ed-83ba969a11ce	2026-12-14	2	2026-12-14 20:08:43.979662-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	1200000	\N	2026-12-14 20:08:51.404795-03	2026-12-14 20:08:53.874715-03	15000	6928	\N	\N	t		f
984f6385-c6d0-4b92-8c9e-b7ba62f01845	c543d24c-fdf8-4a11-b2b4-d77da18d5425	2026-12-15	1	2026-12-15 20:16:36.262986-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	600000	\N	2026-12-15 20:16:36.262986-03	2026-12-15 20:16:36.262986-03	9000	6250	\N	\N	f		f
c8fa324e-7578-4c25-a6bd-468dc872e9a6	c543d24c-fdf8-4a11-b2b4-d77da18d5425	2026-12-15	2	2026-12-15 20:18:47.847969-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	600000	2026-12-15 20:21:24.378191-03	2026-12-15 20:25:01.963671-03	2026-12-15 21:30:19.012326-03	5000	2517	\N	\N	f		f
4fad658a-d053-4f79-b3aa-e69674008c67	c543d24c-fdf8-4a11-b2b4-d77da18d5425	2026-12-15	4	2026-12-15 22:22:14.117182-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	600000	2026-12-15 22:23:18.260547-03	2026-12-15 22:45:35.800127-03	2026-12-15 22:45:41.564413-03	9000	4862	\N	\N	f		f
29012bd6-5a86-4b76-a19c-5e8c257fc5cf	c543d24c-fdf8-4a11-b2b4-d77da18d5425	2026-12-15	5	2026-12-15 22:29:39.690829-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	600000	2026-12-15 22:45:36.319791-03	2026-12-15 22:45:37.009844-03	2026-12-15 23:08:16.641346-03	18000	10561	\N	\N	f		f
9e42edb6-1332-4613-aad3-a37fd9e11a01	c543d24c-fdf8-4a11-b2b4-d77da18d5425	2026-12-15	3	2026-12-15 22:11:06.282154-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	600000	2026-12-15 22:11:42.649812-03	2026-12-15 22:14:59.76473-03	2026-12-15 23:24:28.156005-03	24000	13574	\N	\N	f		f
b60880ca-6408-4bf7-bd39-1f6ba6d07fe2	c543d24c-fdf8-4a11-b2b4-d77da18d5425	2026-12-15	7	2026-12-15 23:25:05.926957-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	600000	\N	2026-12-15 23:25:05.926957-03	2026-12-15 23:25:05.926957-03	4000	3000	\N	\N	f		f
b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	c543d24c-fdf8-4a11-b2b4-d77da18d5425	2026-12-15	6	2026-12-15 23:24:29.930027-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	600000	2026-12-15 23:26:32.828523-03	2026-12-15 23:26:33.738674-03	2026-12-16 00:03:49.829672-03	12500	5910	\N	\N	f		f
ff973a9f-9e5c-4526-83da-5eff7bd94efd	c543d24c-fdf8-4a11-b2b4-d77da18d5425	2026-12-15	8	2026-12-16 00:03:55.305635-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9	entregado	pagado	600000	2026-12-16 00:15:59.586032-03	2026-12-16 00:16:44.340764-03	2026-12-16 00:17:35.847001-03	5000	2517	\N	\N	f		f
6826efce-30da-40ad-97dd-104e75152c1e	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2026-12-16	1	2026-12-16 20:34:36.413419-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-16 20:36:15.278157-03	2026-12-16 20:56:35.821852-03	2026-12-16 21:03:17.850844-03	15000	10860	\N	\N	f		f
d5fd97f9-bfb9-47bd-8592-06da415d40a7	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2026-12-16	2	2026-12-16 20:38:17.904352-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-16 20:38:39.160129-03	2026-12-16 20:56:36.749578-03	2026-12-16 21:03:18.542236-03	12000	6787	\N	\N	f		f
0d25f596-33e1-4f9a-a64b-70c18f8a642f	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2026-12-16	3	2026-12-16 20:39:29.122676-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-16 20:40:19.908407-03	2026-12-16 20:56:37.522018-03	2026-12-16 21:03:19.035705-03	3000	289	\N	\N	f		f
72045ccd-4e77-44be-bc37-4b4eb0115143	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2026-12-16	4	2026-12-16 21:03:44.489788-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-16 21:05:58.633544-03	2026-12-16 21:13:01.769584-03	2026-12-16 21:43:28.946951-03	15996	9151	\N	\N	f		f
b29b450c-9f8f-4229-add3-974058ff208f	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2026-12-16	5	2026-12-16 22:08:39.992026-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-16 22:08:46.208569-03	2026-12-16 22:28:52.767861-03	2026-12-16 22:39:27.364869-03	24000	13574	\N	\N	f		f
2135df51-18e6-4499-8427-3dfcf64c0a1e	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2026-12-16	6	2026-12-16 22:09:48.990667-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-16 22:10:06.824667-03	2026-12-16 22:28:54.003716-03	2026-12-16 22:48:19.260735-03	9000	3939	\N	\N	f		f
43f82a76-37c7-43ce-a7d3-2b2e9a6b3cce	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2026-12-16	7	2026-12-16 22:12:30.081034-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	1200000	2026-12-16 22:12:56.315142-03	2026-12-16 22:28:53.163515-03	2026-12-16 22:48:27.870635-03	15000	6928	\N	\N	f		f
e237e7c4-eb0e-4b87-88ee-1cbd0879d4a7	11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2026-12-16	8	2026-12-16 23:46:02.136043-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-16 23:47:36.770362-03	2026-12-16 23:47:38.267115-03	2026-12-16 23:48:00.09961-03	12000	6787	\N	\N	f		f
34c58b32-b96a-466b-8ffa-85d65784d2c1	23c5e451-4292-45e7-b8f1-9f7c20d78d20	2026-12-17	1	2026-12-17 22:06:13.596561-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-17 22:06:51.812044-03	2026-12-17 22:19:30.278206-03	2026-12-17 22:48:21.787613-03	12000	7548	\N	\N	f		f
4077ea6e-0804-4f2a-bdfd-5f578684c073	23c5e451-4292-45e7-b8f1-9f7c20d78d20	2026-12-17	2	2026-12-17 22:08:04.468993-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	180000	2026-12-17 22:08:13.687389-03	2026-12-17 22:19:31.380897-03	2026-12-17 22:48:22.998886-03	3498	2544	\N	\N	f		f
0b08c158-3bdc-432d-9c27-3e92d7854e4f	23c5e451-4292-45e7-b8f1-9f7c20d78d20	2026-12-17	3	2026-12-17 22:18:04.225237-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-17 22:19:28.540897-03	2026-12-17 22:26:21.300592-03	2026-12-17 22:48:25.103686-03	19000	10551	\N	\N	f		f
fd2e45e1-8c1c-4c4b-a7c5-bae28f034acc	f06309fb-cb7b-4f12-aac3-ed8f231922fa	2026-12-19	3	2026-12-19 21:25:08.360795-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-19 21:26:16.732865-03	2026-12-19 21:46:00.226825-03	2026-12-19 21:50:41.392109-03	10000	5430	\N	\N	f		f
7014df08-f643-4ae7-8c83-ec461936ae69	23c5e451-4292-45e7-b8f1-9f7c20d78d20	2026-12-17	4	2026-12-17 22:23:45.050148-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-17 22:26:20.223492-03	2026-12-17 22:33:16.193787-03	2026-12-17 23:42:19.593794-03	12000	6787	\N	\N	f		f
29289eca-0f95-4ce5-b9f7-d67b4bcccd8c	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	2026-12-18	2	2026-12-18 21:38:38.583061-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-18 21:38:43.829241-03	2026-12-18 21:48:15.158231-03	2026-12-18 22:03:33.169272-03	9000	4939	\N	\N	f		f
ff5c0ade-fdb6-4ba2-b35f-a9ee52c7ce98	23c5e451-4292-45e7-b8f1-9f7c20d78d20	2026-12-17	5	2026-12-17 23:42:13.385675-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-17 23:42:27.83432-03	2026-12-17 23:47:41.529544-03	2026-12-18 00:03:01.072055-03	9000	3939	\N	\N	f		f
d8f974eb-03b6-473c-a9e3-55cb3293577f	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	2026-12-18	1	2026-12-18 21:06:16.458198-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	\N	2026-12-18 21:06:19.327583-03	2026-12-18 21:06:20.223583-03	15000	10860	\N	\N	t		f
792f3d7a-db7d-48d9-be62-54f5a4950a7a	d4af1832-2bd9-4333-9283-33182c309b11	2026-12-20	5	2026-12-21 00:23:40.518845-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-21 00:42:23.909697-03	2026-12-21 00:42:26.135804-03	10000	5830	\N	\N	t		f
74f899d7-ed10-450e-a459-352324fa8c33	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	2026-12-18	3	2026-12-18 21:41:26.529401-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-18 21:41:34.525502-03	2026-12-18 21:51:36.21601-03	2026-12-18 22:03:37.453024-03	15000	10860	\N	\N	f		f
44169c15-1246-4da5-aeb9-2d02d999ca8a	f06309fb-cb7b-4f12-aac3-ed8f231922fa	2026-12-19	4	2026-12-19 21:32:48.166376-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-19 21:35:46.701847-03	2026-12-19 21:45:59.406579-03	2026-12-19 21:58:32.316034-03	12000	7787	\N	\N	f		f
17a03d6f-dea4-4afc-9bcc-efab8cc5ff8e	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	2026-12-18	4	2026-12-18 21:50:40.092026-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	1200000	2026-12-18 21:54:44.443181-03	2026-12-18 22:17:10.336127-03	2026-12-18 22:19:04.334662-03	60000	27712	\N	\N	f		f
a1de9e0f-6ec0-4d07-a671-167ee1b46099	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	2026-12-18	5	2026-12-18 21:55:39.232004-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-18 21:58:26.292799-03	2026-12-18 22:22:38.617007-03	2026-12-18 22:59:51.941217-03	12000	7787	\N	\N	f		f
b8d72463-c0a6-4c71-a27b-1218a2336174	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	2026-12-18	6	2026-12-18 22:01:23.373577-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-18 22:02:22.370203-03	2026-12-18 22:23:20.726969-03	2026-12-18 22:59:52.720392-03	9000	4939	\N	\N	f		f
1494273c-e721-4b77-94de-bf96739572bd	c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	2026-12-18	7	2026-12-18 22:12:13.394244-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-18 22:28:31.569775-03	2026-12-18 22:28:33.620601-03	2026-12-18 22:59:56.301016-03	18000	11149	\N	\N	f		f
9a6b1f89-10da-4d38-ad5a-5fd844646cd1	cf086bf7-4067-4f84-8cfa-164abba312a3	2026-12-19	1	2026-12-19 00:35:42.971248-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-19 00:35:45.290942-03	2026-12-19 00:35:46.460423-03	9000	4939	\N	\N	t		f
06f5b063-5e60-4752-b75a-b487c3a2f48a	f06309fb-cb7b-4f12-aac3-ed8f231922fa	2026-12-19	5	2026-12-19 23:00:38.343427-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-19 23:05:49.774687-03	2026-12-19 23:05:53.920063-03	2026-12-19 23:21:35.418184-03	9000	4939	\N	\N	f		f
c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	f06309fb-cb7b-4f12-aac3-ed8f231922fa	2026-12-19	2	2026-12-19 21:22:23.533528-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-19 21:23:19.238331-03	2026-12-19 21:45:58.756597-03	2026-12-19 21:50:40.356746-03	27996	17250	\N	\N	f		f
27f81893-fd5f-4887-a28d-755ab79af0ae	f06309fb-cb7b-4f12-aac3-ed8f231922fa	2026-12-19	6	2026-12-20 00:31:27.909103-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-20 00:31:27.909103-03	2026-12-20 00:31:27.909103-03	4000	3000	\N	\N	f		f
f155fc88-e153-44ce-8a0d-1f9e192a8137	d4af1832-2bd9-4333-9283-33182c309b11	2026-12-20	1	2026-12-20 22:36:00.966342-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-20 22:40:38.852857-03	2026-12-20 22:59:35.879968-03	2026-12-20 23:02:41.882146-03	27996	19722	\N	\N	f		f
5b617b83-a026-4355-9e12-9d7adaa81c98	d4af1832-2bd9-4333-9283-33182c309b11	2026-12-20	6	2026-12-21 00:32:28.067079-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	1200000	\N	2026-12-21 00:52:07.437314-03	2026-12-21 00:52:11.148338-03	15000	6928	\N	\N	t		f
0a97f7c8-016c-4e82-8ca6-410bf0e171a4	d4af1832-2bd9-4333-9283-33182c309b11	2026-12-20	2	2026-12-20 22:42:24.554271-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-20 22:42:29.928029-03	2026-12-20 22:59:36.943008-03	2026-12-20 23:02:46.418024-03	18000	9878	\N	\N	f		f
ad692239-4691-43bd-973a-ec236fcb75e0	d4af1832-2bd9-4333-9283-33182c309b11	2026-12-20	3	2026-12-20 23:11:02.844548-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-20 23:11:15.905586-03	2026-12-20 23:14:46.172405-03	2026-12-20 23:34:36.388312-03	12000	7860	\N	\N	f		f
a785b7bd-7b15-41ec-afc0-7e024318734f	d4af1832-2bd9-4333-9283-33182c309b11	2026-12-20	4	2026-12-20 23:50:02.64036-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-20 23:50:02.64036-03	2026-12-20 23:50:02.64036-03	4000	3000	\N	\N	f		f
c8e6283c-11c6-41c7-be5e-076e8576b53e	d4af1832-2bd9-4333-9283-33182c309b11	2026-12-20	7	2026-12-21 00:41:59.723386-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-21 00:55:20.390377-03	2026-12-21 00:55:21.533382-03	6000	3774	\N	\N	t		f
6097f2cf-7196-4dd5-9613-e62f57634400	48f4e776-2bdb-418a-b32f-fce7c25e585e	2026-12-21	1	2026-12-21 18:07:50.320705-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	cancelado	pagado	900000	\N	\N	\N	10000	5430	2026-12-21 18:08:07.608267-03	test	f		f
cda51249-dad6-46c9-80e2-3452f374d4ab	aef1942e-dc47-437d-84bf-bed06e2ea6bd	2026-12-22	1	2026-12-22 21:51:37.022049-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	1200000	\N	2026-12-22 21:51:39.834192-03	2026-12-22 21:51:40.790823-03	15000	6928	\N	\N	t		f
62e810b2-36b7-4e44-a0bc-987c90df16b9	aef1942e-dc47-437d-84bf-bed06e2ea6bd	2026-12-22	2	2026-12-22 21:51:54.757547-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-22 21:52:35.980027-03	2026-12-22 21:55:31.471624-03	2026-12-22 22:18:43.92788-03	10000	6034	\N	\N	f		f
df2a9d64-a4a4-4e3d-928e-05954d05a44c	aef1942e-dc47-437d-84bf-bed06e2ea6bd	2026-12-22	5	2026-12-22 22:41:52.163697-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-22 22:42:24.654711-03	2026-12-22 22:59:45.297034-03	2026-12-22 23:18:56.906045-03	15000	10860	\N	\N	f		f
dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	aef1942e-dc47-437d-84bf-bed06e2ea6bd	2026-12-22	3	2026-12-22 22:12:37.310916-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	1200000	2026-12-22 22:15:41.853341-03	2026-12-22 22:24:46.74448-03	2026-12-22 22:57:12.892696-03	27000	14715	\N	\N	f		f
cdc58ffe-e13a-46eb-85e9-a0e8675d8def	aef1942e-dc47-437d-84bf-bed06e2ea6bd	2026-12-22	4	2026-12-22 22:39:49.132909-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	1200000	2026-12-22 22:40:30.587193-03	2026-12-22 22:59:44.32509-03	2026-12-22 23:17:08.374412-03	31996	17846	\N	\N	f		f
8dcf6e63-58ed-42dd-b042-d3bd30c816e0	aef1942e-dc47-437d-84bf-bed06e2ea6bd	2026-12-22	6	2026-12-22 23:18:01.572734-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-22 23:18:10.382086-03	2026-12-22 23:35:41.044655-03	2026-12-22 23:35:41.832308-03	14500	8361	\N	\N	t		f
7a1b5766-f8c0-4ab0-90fd-3960e7c8df06	70c1f44f-0e52-4a69-9972-d914a15f28d2	2026-12-23	1	2026-12-23 21:34:24.64054-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-23 21:34:29.401649-03	2026-12-23 21:42:31.228017-03	2026-12-23 22:59:51.438848-03	15000	10860	\N	\N	f		f
a9ac46b3-42cc-44d8-896c-2e35c53cd89c	70c1f44f-0e52-4a69-9972-d914a15f28d2	2026-12-23	4	2026-12-23 23:15:07.004582-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-23 23:15:37.480844-03	2026-12-23 23:23:36.719472-03	2026-12-23 23:58:12.962185-03	12000	7787	\N	\N	f		f
83b8c717-a654-41f6-b78e-ccbf58cb72df	70c1f44f-0e52-4a69-9972-d914a15f28d2	2026-12-23	2	2026-12-23 22:59:55.650433-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-23 23:01:41.130632-03	2026-12-23 23:12:42.103627-03	2026-12-23 23:30:35.802076-03	12000	7787	\N	\N	f		f
c2417df9-4981-44d6-8c8c-855e7a1ccfeb	70c1f44f-0e52-4a69-9972-d914a15f28d2	2026-12-23	3	2026-12-23 23:06:07.599318-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-23 23:07:55.801913-03	2026-12-23 23:15:36.225705-03	2026-12-23 23:30:40.401967-03	12000	7548	\N	\N	f		f
aaff855f-2af3-4b05-a816-ed80f26e845d	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	1	2026-12-25 20:15:45.617737-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-25 20:19:29.738627-03	2026-12-25 20:37:07.331267-03	2026-12-25 21:11:52.60524-03	5000	3017	\N	\N	f		f
c71f5917-4a9a-47b6-911d-0e3ab0768dbc	70c1f44f-0e52-4a69-9972-d914a15f28d2	2026-12-23	5	2026-12-23 23:33:51.894038-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-23 23:36:08.78237-03	2026-12-23 23:36:11.052632-03	2026-12-23 23:58:16.238148-03	8000	4713	\N	\N	f		f
eacf5fb1-0445-4613-9185-2313f088a6b1	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	2	2026-12-25 20:18:25.194419-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-25 20:18:25.194419-03	2026-12-25 20:18:25.194419-03	4000	3000	\N	\N	f		f
8bc33ab7-81fa-4aa5-8e4e-038974cdddb9	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	3	2026-12-25 21:29:11.950345-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-25 21:32:59.183505-03	2026-12-25 21:54:26.012644-03	2026-12-25 21:56:08.021687-03	15000	10860	\N	\N	f		f
37639975-4bc8-408b-8e7e-aa69de855731	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	4	2026-12-25 21:37:34.976474-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-25 21:41:47.504181-03	2026-12-25 22:11:02.101005-03	2026-12-25 22:21:24.984561-03	14000	7902	\N	\N	f		f
853d97ac-c94a-4a73-81ef-d82bd146a48d	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	5	2026-12-25 22:15:03.837836-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-25 22:15:08.45415-03	2026-12-25 22:25:56.083913-03	2026-12-25 22:37:25.520596-03	5000	3017	\N	\N	f		f
41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	6	2026-12-25 22:35:10.10499-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-25 22:35:21.913851-03	2026-12-25 23:01:46.923374-03	2026-12-25 23:01:51.235921-03	21000	12630	\N	\N	f		f
aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	9	2026-12-25 23:06:27.660827-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-25 23:29:44.17428-03	2026-12-25 23:43:28.317089-03	2026-12-25 23:44:52.852358-03	32000	19051	\N	\N	f		f
8ee424ec-ee8d-404d-854a-cc528a2226b0	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	7	2026-12-25 23:00:58.959244-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-25 23:01:50.385958-03	2026-12-25 23:29:47.643648-03	2026-12-25 23:30:39.460801-03	30000	18936	\N	\N	f		f
7c4baaeb-b233-4b9a-a261-24478ee4d263	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	8	2026-12-25 23:04:21.654629-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	1200000	2026-12-25 23:08:31.416931-03	2026-12-25 23:29:47.245809-03	2026-12-25 23:36:02.581566-03	15000	6928	\N	\N	f		f
7c58fc19-3f86-47e0-a67f-b37ab086c92e	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	10	2026-12-25 23:49:44.977875-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-25 23:50:30.349698-03	2026-12-26 00:07:33.455855-03	2026-12-26 00:22:04.292724-03	22000	11581	\N	\N	f		f
ee93ff63-602c-4b31-b6d2-d3ee5f2e90d7	3a3d5bb3-2e79-493d-99d9-5cedfe34b104	2026-12-29	6	2026-12-29 23:04:55.313603-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-29 23:07:42.222364-03	2026-12-29 23:07:43.145079-03	2026-12-29 23:24:08.105297-03	7500	3893	\N	\N	f		f
167e46fb-77ce-49e1-b1c2-6722dac52b93	fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	11	2026-12-26 00:22:13.420233-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-26 01:01:52.133394-03	2026-12-26 01:01:59.470004-03	5000	3017	\N	\N	t		f
4233bddc-5e66-4008-8a25-84e02b24d5e3	45952646-b53c-4281-97df-de7973ff19b0	2026-12-26	1	2026-12-26 22:19:00.918018-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-26 23:40:25.263331-03	2026-12-26 23:40:26.102141-03	12000	7787	\N	\N	t		f
b1288ec7-c3a9-4a52-be0a-91bd358a2c0e	45952646-b53c-4281-97df-de7973ff19b0	2026-12-26	2	2026-12-26 23:42:22.294487-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-26 23:42:25.434545-03	2026-12-27 00:17:41.377099-03	5000	3017	\N	\N	t		f
d636184e-5046-4c1e-b3c9-ac973f8b29b9	45952646-b53c-4281-97df-de7973ff19b0	2026-12-26	3	2026-12-27 00:17:52.137974-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	\N	2026-12-27 00:18:58.490875-03	2026-12-27 00:38:15.685073-03	12000	7787	\N	\N	t		f
5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	32f058bd-795a-48fa-ab68-44f7947ac48e	2026-12-27	2	2026-12-27 21:25:31.857023-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-27 21:26:33.878761-03	2026-12-27 21:26:35.544145-03	2026-12-27 22:05:11.392433-03	20000	11464	\N	\N	f		f
1d447fed-a634-4bc1-9700-eeb9e362bced	32f058bd-795a-48fa-ab68-44f7947ac48e	2026-12-27	7	2026-12-27 22:59:21.401326-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-27 22:59:23.732788-03	2026-12-27 23:06:31.280805-03	2026-12-27 23:13:03.668754-03	3000	289	\N	\N	f		f
fc19bb61-0b56-4bae-8faa-cdbca8015cce	32f058bd-795a-48fa-ab68-44f7947ac48e	2026-12-27	1	2026-12-27 21:14:02.210508-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-27 21:23:22.385471-03	2026-12-27 21:23:23.343868-03	2026-12-27 22:07:48.817336-03	15000	10860	\N	\N	f		f
1fa430d4-564e-464c-a9c9-13fb04f8f605	32f058bd-795a-48fa-ab68-44f7947ac48e	2026-12-27	6	2026-12-27 22:57:46.24618-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2026-12-27 22:57:57.886319-03	2026-12-27 23:06:30.68344-03	2026-12-27 23:13:04.349903-03	15000	10860	\N	\N	f		f
a39416d9-3bfb-47b9-9afa-c98248d98552	32f058bd-795a-48fa-ab68-44f7947ac48e	2026-12-27	3	2026-12-27 22:07:52.907686-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-27 22:08:07.955984-03	2026-12-27 22:24:55.838537-03	2026-12-27 22:26:59.413367-03	31500	19467	\N	\N	f		f
eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	32f058bd-795a-48fa-ab68-44f7947ac48e	2026-12-27	5	2026-12-27 22:21:25.555073-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-27 22:24:58.519962-03	2026-12-27 22:41:23.848185-03	2026-12-27 22:41:31.491515-03	9000	4939	\N	\N	t		f
a0f87313-d73d-4998-8e75-43cc2e2ff842	32f058bd-795a-48fa-ab68-44f7947ac48e	2026-12-27	4	2026-12-27 22:19:56.655623-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	1200000	2026-12-27 22:24:57.530398-03	2026-12-27 22:43:33.25749-03	2026-12-27 22:43:34.067358-03	22500	10821	\N	\N	t		f
ec77a92f-6a2f-415f-9e9f-3752816b6c78	3a3d5bb3-2e79-493d-99d9-5cedfe34b104	2026-12-29	1	2026-12-29 20:54:12.849864-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-29 21:01:07.018782-03	2026-12-29 21:06:15.444313-03	2026-12-29 21:44:16.584123-03	12000	7787	\N	\N	f		f
4a8c1620-823a-4ab5-81cd-7f6ba45c443c	3a3d5bb3-2e79-493d-99d9-5cedfe34b104	2026-12-29	2	2026-12-29 21:44:24.879796-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-29 21:45:23.58861-03	2026-12-29 21:56:35.28241-03	2026-12-29 22:11:01.141081-03	14000	9034	\N	\N	f		f
b10f03d7-6794-425c-8d46-9a8068b26a74	3a3d5bb3-2e79-493d-99d9-5cedfe34b104	2026-12-29	4	2026-12-29 22:11:09.19833-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	1200000	2026-12-29 22:12:27.201717-03	2026-12-29 22:20:26.547916-03	2026-12-29 22:30:57.883714-03	15000	6928	\N	\N	f		f
2d22f628-2415-4587-813a-94c368eabd34	3a3d5bb3-2e79-493d-99d9-5cedfe34b104	2026-12-29	3	2026-12-29 21:46:13.099008-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-29 21:46:25.126021-03	2026-12-29 21:56:36.555894-03	2026-12-29 22:32:29.065634-03	8100	4431	\N	\N	f		f
8b68c75e-6abe-4fe7-8e6c-4350f3cb7e43	3a3d5bb3-2e79-493d-99d9-5cedfe34b104	2026-12-29	5	2026-12-29 22:15:16.536094-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-29 22:20:27.784767-03	2026-12-29 22:24:30.219983-03	2026-12-29 22:32:35.674646-03	4500	2931	\N	\N	f		f
485da9a6-9716-4746-a0f5-f576e557bfd4	ba07d015-6ef9-4206-9236-2d0fb834742b	2026-12-30	1	2026-12-30 21:58:28.516141-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-30 21:58:46.177357-03	2026-12-30 22:06:52.479279-03	2026-12-30 22:26:28.654164-03	15000	7355	\N	\N	f		f
76037859-fd7c-47ab-8ed7-8e01fd7ea015	ba07d015-6ef9-4206-9236-2d0fb834742b	2026-12-30	4	2026-12-30 22:28:34.099882-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-30 22:28:47.761766-03	2026-12-30 22:39:48.181837-03	2026-12-30 22:44:34.015444-03	9000	4939	\N	\N	f		f
8a55af92-834d-4a75-afa2-f643690b7670	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	2	2027-01-01 21:13:57.253849-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2027-01-01 21:14:33.878597-03	2027-01-01 21:23:19.513108-03	2027-01-01 21:36:05.56199-03	18000	10860	\N	\N	f		f
ceb68af2-bddc-4ed0-b4a1-d766224c2a41	ba07d015-6ef9-4206-9236-2d0fb834742b	2026-12-30	3	2026-12-30 22:25:21.885371-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-30 22:25:34.799449-03	2026-12-30 22:39:47.532835-03	2026-12-30 22:51:06.474861-03	14500	8416	\N	\N	f		f
e58195d6-2ad2-491b-8655-5987ffe25547	ba07d015-6ef9-4206-9236-2d0fb834742b	2026-12-30	2	2026-12-30 22:15:33.210534-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-30 22:20:45.484213-03	2026-12-30 22:20:46.190817-03	2026-12-30 22:59:30.598886-03	12000	7787	\N	\N	f		f
c0dfafa1-4434-45f2-b54b-78cb82324d01	ba07d015-6ef9-4206-9236-2d0fb834742b	2026-12-30	5	2026-12-30 22:47:37.960919-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-12-30 22:47:41.530802-03	2026-12-30 22:52:21.140542-03	2026-12-30 23:20:24.292111-03	10000	3678	\N	\N	f		f
407a91bd-2029-4373-ae60-e074b73d19b3	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	1	2027-01-01 21:12:06.820609-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2027-01-01 21:14:32.818128-03	2027-01-01 21:23:17.635775-03	2027-01-01 21:37:27.72194-03	10000	4939	\N	\N	f		f
ae390769-86d3-4529-9bf4-acee2f6d7703	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	4	2027-01-01 21:47:29.301115-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pendiente	600000	\N	\N	\N	10000	6034	2027-01-01 21:47:57.801866-03	Cargado por error	f		f
8c3e7a2a-1d45-4cee-a61b-0bba1f375107	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	3	2027-01-01 21:46:30.792338-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2027-01-01 21:47:04.169177-03	2027-01-01 22:00:59.350162-03	2027-01-01 22:03:23.184396-03	18000	9254	\N	\N	f		f
ba14054f-f94a-48a1-9ddd-79735c84cd9c	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	5	2027-01-01 22:28:54.054118-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2027-01-01 22:30:20.17146-03	2027-01-01 22:39:28.091375-03	2027-01-01 22:48:56.477515-03	18000	10860	\N	\N	f		f
b9235a99-026b-4071-8528-4ef16ed3ec99	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	7	2027-01-01 22:44:03.316143-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	900000	2027-01-01 22:49:00.611887-03	2027-01-01 23:11:48.732183-03	2027-01-01 23:13:21.103379-03	24000	11438	\N	\N	f		f
9bcde44d-916d-4e91-9174-eb92706ffc39	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	8	2027-01-01 22:44:35.213463-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pendiente	600000	2027-01-01 22:49:30.86537-03	\N	\N	15000	8255	2027-01-01 22:50:16.586903-03	Cargado por error	f		f
32df829c-fe5b-4d5b-8ce2-a4d528a828e2	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	6	2027-01-01 22:39:18.349717-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2027-01-01 22:39:26.819305-03	2027-01-01 22:59:54.500778-03	2027-01-01 23:00:25.20389-03	20500	9604	\N	\N	f		f
1a2611af-29cd-4481-83b5-b20562e3821a	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	10	2027-01-01 22:50:25.36488-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2027-01-01 22:52:25.621632-03	2027-01-01 23:13:02.651393-03	2027-01-01 23:15:02.617553-03	15000	7355	\N	\N	f		f
22ce989b-aeb7-4609-834d-533cae1d5a4d	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	11	2027-01-01 23:21:27.446959-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2027-01-01 23:21:31.449037-03	2027-01-01 23:23:06.413464-03	2027-01-01 23:41:20.836916-03	10000	4939	\N	\N	f		f
f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	9	2027-01-01 22:48:21.426633-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2027-01-01 22:49:31.673599-03	2027-01-01 23:13:01.28392-03	2027-01-01 23:24:28.235584-03	14000	6237	\N	\N	f		f
39a360f3-0077-4dde-a09f-a55e34025c14	bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	12	2027-01-01 23:30:36.666357-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2027-01-01 23:31:07.208761-03	2027-01-01 23:31:07.751761-03	2027-01-01 23:46:30.776696-03	8500	3893	\N	\N	f		f
\.


--
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.payments (id, order_id, method, amount, given, change, at, by_user) FROM stdin;
e6fdc725-fcc4-4ff2-8ad9-9bf38b9464bf	c58e3360-54f4-4611-9f7e-2fa6de72a527	efectivo	4500	4500	0	2026-12-03 21:34:00.646265-03	3e48deac-9672-4089-8718-47eedb8b61fb
dcdf6f85-d3b2-4156-af28-bc77ef827bae	c58e3360-54f4-4611-9f7e-2fa6de72a527	efectivo	-4500	\N	\N	2026-12-04 20:09:51.80585-03	3e48deac-9672-4089-8718-47eedb8b61fb
16a73afe-3294-4c71-8b9e-1d91cb228443	6163d05e-e570-4fd0-907c-9295930a7556	efectivo	26000	30000	4000	2026-12-04 20:28:29.260661-03	3e48deac-9672-4089-8718-47eedb8b61fb
2351b97d-aebf-4498-b052-ba4156a70bd3	23de0585-8964-49ed-9b55-97e3a68e6fe3	transferencia	5000	\N	\N	2026-12-04 21:06:18.655625-03	3e48deac-9672-4089-8718-47eedb8b61fb
89bc7606-4a89-4c00-a512-c6269697f527	1549433e-8fe8-40c0-a6ff-a8968a274c89	efectivo	21000	41000	20000	2026-12-04 21:57:29.668058-03	3e48deac-9672-4089-8718-47eedb8b61fb
2abefd37-076d-4900-ba5b-8b9293bf8a79	c7ce1da2-07f1-42a7-87c2-fce20c81bcee	transferencia	5000	\N	\N	2026-12-04 21:58:07.454716-03	3e48deac-9672-4089-8718-47eedb8b61fb
aedad7ab-1313-4e56-9551-4c926ac8110d	6b745301-5d14-438a-8c35-e4ce52ebff05	transferencia	6000	\N	\N	2026-12-04 22:03:24.120675-03	3e48deac-9672-4089-8718-47eedb8b61fb
a673c784-37e7-4835-b9ba-6a7e2dc01f36	275b52e4-6afe-4682-9dbe-56c987082593	transferencia	6000	\N	\N	2026-12-04 22:08:28.818056-03	3e48deac-9672-4089-8718-47eedb8b61fb
2ff40ed6-429b-4c82-9c49-e503726743fa	61dde5b6-5117-43fb-8156-ab025e7210a0	transferencia	12000	\N	\N	2026-12-04 22:15:12.996168-03	3e48deac-9672-4089-8718-47eedb8b61fb
6aaf8d20-7700-4604-b547-5555b704ae81	d7888068-dea1-4a31-afc7-850cd4d1aacb	transferencia	13000	\N	\N	2026-12-04 22:20:31.93137-03	3e48deac-9672-4089-8718-47eedb8b61fb
170c33e0-5457-495c-902b-563579ec11ba	f46f4ba8-2686-4821-8d28-103f68f3054e	efectivo	24000	24000	0	2026-12-04 22:30:14.110708-03	3e48deac-9672-4089-8718-47eedb8b61fb
4deb27e7-07ea-495a-b1a8-bb1e4894452a	f46f887a-bfd8-42e0-9996-142476588aac	efectivo	12000	12000	0	2026-12-04 22:33:18.270066-03	3e48deac-9672-4089-8718-47eedb8b61fb
ff311ac5-7158-42b7-9c01-01d8c28ef58c	d41f198c-fce2-4ac6-adee-c791989fd7bb	efectivo	20000	20000	0	2026-12-04 22:41:18.023307-03	3e48deac-9672-4089-8718-47eedb8b61fb
b835b08f-4703-42ac-817c-767e49a70e3b	548e6d9a-eb2a-4454-810e-db0b824a7f26	efectivo	6000	6000	0	2026-12-04 22:45:50.668312-03	3e48deac-9672-4089-8718-47eedb8b61fb
a3de5bf6-0de3-47f7-9831-c6a68320fe39	dc3836a3-d7d0-4f54-ba71-adbeedf53ec6	efectivo	18000	18000	0	2026-12-04 23:09:15.318106-03	3e48deac-9672-4089-8718-47eedb8b61fb
ead68099-bf40-4e50-9fc1-9bd67496815f	998dc45c-bc70-492c-9105-fd5bd4f04f68	efectivo	21000	21000	0	2026-12-04 23:33:21.964396-03	3e48deac-9672-4089-8718-47eedb8b61fb
50c61d13-715d-42da-9571-c7a05733c2fc	e7244c43-492b-4575-9480-60734e1467ed	transferencia	12000	\N	\N	2026-12-05 00:33:49.575304-03	3e48deac-9672-4089-8718-47eedb8b61fb
495e92c6-a006-4f52-bb96-1bb094cc837a	4433879f-121e-48b8-b992-ba8daf7deb72	transferencia	6000	\N	\N	2026-12-05 00:34:29.973447-03	3e48deac-9672-4089-8718-47eedb8b61fb
647b99e8-2ac1-4762-9924-e069a521cbac	4f6e0118-d074-4f34-8dfa-1556ca381547	transferencia	4000	\N	\N	2026-12-05 01:13:09.895098-03	3e48deac-9672-4089-8718-47eedb8b61fb
8dae70f4-4b80-472f-a509-5ee2abfb7573	145e7f9f-6748-4af2-8c4c-4001b1df3625	efectivo	6000	6000	0	2026-12-05 01:16:08.528757-03	3e48deac-9672-4089-8718-47eedb8b61fb
531296e6-4c2f-4bf0-973f-fa3605f3a582	8e2c8dfb-255a-4df5-ba9f-2ec449d42f6e	efectivo	10000	10000	0	2026-12-05 04:18:19.584183-03	3e48deac-9672-4089-8718-47eedb8b61fb
81158434-7d2d-4dce-87c3-2742d5255a45	82529d94-7ec5-4986-96c1-b858b792466b	efectivo	15000	15000	0	2026-12-05 04:45:44.205581-03	3e48deac-9672-4089-8718-47eedb8b61fb
1a32db0b-5b0d-4fba-8d1e-3d3e72bde747	e159cae4-8ecd-4d65-bf93-104a76980912	transferencia	49996	\N	\N	2026-12-05 21:16:00.958304-03	3e48deac-9672-4089-8718-47eedb8b61fb
a95f3270-d7c7-4913-b145-71bf70934813	b59b969f-fc02-462f-be24-d6b1ef642f2d	transferencia	15000	\N	\N	2026-12-05 22:07:27.076547-03	3e48deac-9672-4089-8718-47eedb8b61fb
02cbc6b4-9da1-4e36-b38a-3198fbbe3b39	ece158db-dc77-406c-9830-a63d6cc9c123	transferencia	6996	\N	\N	2026-12-05 22:10:10.212193-03	3e48deac-9672-4089-8718-47eedb8b61fb
b171aa27-e5f3-42ab-8046-fcaa14065092	f92cbd00-2544-426f-9dc5-7fd3df709cd1	efectivo	10000	10000	0	2026-12-05 22:29:13.650301-03	3e48deac-9672-4089-8718-47eedb8b61fb
17600eec-47c8-4b7c-9c06-028918b3cd94	e1d1af5c-726b-4900-af4a-07457ba53a29	efectivo	13992	13992	0	2026-12-05 23:07:06.507728-03	3e48deac-9672-4089-8718-47eedb8b61fb
b64857dd-a7e0-4e27-abb6-eb2988343566	6eb7d0ec-6f55-46dd-8468-dc1b9ec331c8	efectivo	12000	12000	0	2026-12-06 00:09:50.783281-03	3e48deac-9672-4089-8718-47eedb8b61fb
f20fb790-86e8-42fd-9417-5813e5d6c075	962a86dd-c7c0-4f21-84dd-c02c59f6bb17	transferencia	24000	\N	\N	2026-12-06 00:31:48.681977-03	3e48deac-9672-4089-8718-47eedb8b61fb
16b75529-e114-490d-91de-596ece998919	3948437a-cf04-44c3-a41b-828fe5de2961	efectivo	4500	4500	0	2026-12-06 01:20:41.340091-03	3e48deac-9672-4089-8718-47eedb8b61fb
4358262e-60ec-431f-ba20-1d7214341365	6633ceeb-66cc-404e-8c9c-d4b1df211d97	efectivo	15000	15000	0	2026-12-06 01:20:49.59896-03	3e48deac-9672-4089-8718-47eedb8b61fb
daa37468-f109-4cf0-830b-8cbd39b5a70a	4670a26c-d7f7-46d9-9174-cc9e42d841a6	transferencia	18000	\N	\N	2026-12-06 21:30:11.824913-03	3e48deac-9672-4089-8718-47eedb8b61fb
9c210508-0de6-4d7b-ac1e-5789eb9dbb3e	bf043313-4f07-435d-9b94-cd948d926506	transferencia	7500	\N	\N	2026-12-06 22:11:34.793341-03	3e48deac-9672-4089-8718-47eedb8b61fb
a5fc9b10-f16e-465d-abe8-c50e37019d7c	94d60b69-68ec-4fc8-bd84-e0f283a66aef	transferencia	12000	\N	\N	2026-12-06 22:28:16.042001-03	3e48deac-9672-4089-8718-47eedb8b61fb
b81e82fc-0d42-46f0-8eea-57df34098680	cb09444d-06c4-477c-9fdb-605ae193f013	efectivo	18000	18000	0	2026-12-06 23:15:22.024772-03	3e48deac-9672-4089-8718-47eedb8b61fb
1b12ec1b-52e0-4f9d-ab61-0f347fdc5b85	822198c9-d01d-4672-b07e-472b55d3e801	transferencia	26000	\N	\N	2026-12-06 23:32:56.221226-03	3e48deac-9672-4089-8718-47eedb8b61fb
94f899b1-e1b6-4a38-852a-aedec6de9523	5bafd64d-ca53-4a96-a39f-b559a59dd473	transferencia	12000	\N	\N	2026-12-06 23:41:43.598325-03	3e48deac-9672-4089-8718-47eedb8b61fb
85ba0998-a6b0-4d72-850e-f2c9f90d01c1	963fb84d-17e2-4770-a74d-59dacee5a4ea	transferencia	10000	\N	\N	2026-12-07 00:30:34.401973-03	3e48deac-9672-4089-8718-47eedb8b61fb
58ee5024-1087-4bbd-82bd-2740580389cc	82ca4b94-b384-4915-ac24-38ceea47f69b	transferencia	7500	\N	\N	2026-12-07 00:44:57.907108-03	3e48deac-9672-4089-8718-47eedb8b61fb
907c199e-a505-497b-8ccf-e6992d9e7a25	a0d69563-38ac-4ad0-83f3-e314ee36bb40	transferencia	12000	\N	\N	2026-12-07 00:55:08.867672-03	3e48deac-9672-4089-8718-47eedb8b61fb
56539ee0-8c49-446d-9175-06fb280503a3	cda4e1af-1efe-41cb-b276-eea3b911b9a7	transferencia	27000	\N	\N	2026-12-07 21:25:53.018531-03	3e48deac-9672-4089-8718-47eedb8b61fb
fc1afa6c-e0b0-4215-828e-c68cadb4e01b	e2cbff0b-cd95-4405-ab48-fafc59a2f76f	efectivo	12000	12000	0	2026-12-07 21:42:31.804599-03	3e48deac-9672-4089-8718-47eedb8b61fb
1b7aeddd-1142-4380-9e29-d87984faaffa	cdfc6632-b1b7-48c8-946b-1e8cd6cfb284	transferencia	36996	\N	\N	2026-12-07 22:07:20.713469-03	3e48deac-9672-4089-8718-47eedb8b61fb
fc5bd113-e506-46e2-8a5e-76095857766e	a5525f72-f442-481b-b284-13f626418b15	efectivo	15000	15000	0	2026-12-07 22:30:40.122433-03	3e48deac-9672-4089-8718-47eedb8b61fb
a20cf53b-345b-47ab-a0ad-e27d9a8d416c	aef56659-f1a8-46cf-afaa-9cf1cfcb4dfc	efectivo	5500	5500	0	2026-12-07 22:31:11.429504-03	3e48deac-9672-4089-8718-47eedb8b61fb
26c54ac7-1974-4506-96f5-b506695b06ba	725fc272-338c-4528-9028-b39124bc3653	transferencia	18000	\N	\N	2026-12-07 22:55:20.269009-03	3e48deac-9672-4089-8718-47eedb8b61fb
005f2da0-ca3f-4863-8ab4-205824e466f0	db44257a-4652-4ebf-b2c4-cd861c5e0484	transferencia	15000	\N	\N	2026-12-07 23:07:21.036263-03	3e48deac-9672-4089-8718-47eedb8b61fb
b80d6e2a-220a-483e-9f39-755c73588546	0e50894c-5a51-4e54-90d6-b74470bb80f8	efectivo	5000	5000	0	2026-12-08 00:42:02.833388-03	3e48deac-9672-4089-8718-47eedb8b61fb
b671ca60-6d00-400b-8dcd-65af2cdcdee3	67360aaf-3ce8-4332-aeae-c17ba74d841f	efectivo	27000	27000	0	2026-12-08 00:45:43.384211-03	3e48deac-9672-4089-8718-47eedb8b61fb
5713508f-8f64-413e-a75b-35f7c2095450	04cc0a39-e1e6-41df-8597-10c4b7b713e5	transferencia	15000	\N	\N	2026-12-08 01:04:54.032758-03	3e48deac-9672-4089-8718-47eedb8b61fb
d094eac5-9fab-45c5-89b2-80a59446d43e	328ee2e9-b5ab-40d6-9c04-7234867e41ba	efectivo	18000	18000	0	2026-12-08 01:08:01.204764-03	3e48deac-9672-4089-8718-47eedb8b61fb
dbe12458-f4d6-48ee-8093-857f6437eeee	fb43e428-3eab-4093-ab30-ae6d482e890a	efectivo	12000	12000	0	2026-12-08 21:53:27.085741-03	3e48deac-9672-4089-8718-47eedb8b61fb
f91ac618-e28d-4567-8f35-03d9c18d4912	fef93d94-5212-4220-9c0e-100fcbb44757	efectivo	3000	3000	0	2026-12-08 22:18:49.60643-03	3e48deac-9672-4089-8718-47eedb8b61fb
b9d96bce-b7ca-4da5-b9a2-408054b75fe5	1802301d-5904-4e87-8b11-b97aefd3464c	transferencia	20000	\N	\N	2026-12-08 22:37:27.310862-03	3e48deac-9672-4089-8718-47eedb8b61fb
cbcd5194-f952-4fae-9c73-3f08918ae217	df4f7c9e-7517-4a21-b3de-db0bd603dbe4	transferencia	10000	\N	\N	2026-12-08 23:07:49.104087-03	3e48deac-9672-4089-8718-47eedb8b61fb
5aa5c174-b362-4299-943b-d9580e7d8058	064a63ce-4aed-438a-b42a-02f841b5b29a	efectivo	9000	9000	0	2026-12-09 00:34:18.38112-03	3e48deac-9672-4089-8718-47eedb8b61fb
5d89896a-d816-4b18-ae66-82d6c8a22ac0	6210b15c-c5d3-4bae-af75-1a5f20e19f8b	transferencia	12000	\N	\N	2026-12-09 00:38:07.904717-03	3e48deac-9672-4089-8718-47eedb8b61fb
ba5b89b0-6ae0-4bde-98ae-354b8d31fe2f	452fdd5d-a50e-4253-92d5-16afbebc9d46	efectivo	4500	4500	0	2026-12-09 00:38:13.552368-03	3e48deac-9672-4089-8718-47eedb8b61fb
dd071cd6-a4f1-443f-811f-700cc2fc76bb	d94c246c-5990-48f9-9208-066ebc3e8e25	transferencia	31500	\N	\N	2026-12-09 22:18:58.407808-03	3e48deac-9672-4089-8718-47eedb8b61fb
817e077f-2bc3-48f5-bc9c-8f937a614558	36c8301e-a3c4-4f9f-9481-446e44e0e957	efectivo	15000	15000	0	2026-12-09 22:19:09.614356-03	3e48deac-9672-4089-8718-47eedb8b61fb
9fd09d5b-08c1-4cce-a482-e6d6f01bd705	955c93f5-3537-4a98-a28e-7fea732e9214	transferencia	15000	\N	\N	2026-12-09 22:35:14.407262-03	3e48deac-9672-4089-8718-47eedb8b61fb
e95c4bf6-1bab-4afd-b8ba-185b963a6b73	17c53375-0592-4140-9ee9-556c6f69aae5	transferencia	3000	\N	\N	2026-12-09 22:35:22.615042-03	3e48deac-9672-4089-8718-47eedb8b61fb
9300fbdd-4212-4bcb-9d58-3a7033fab9a8	9aac3283-a5ad-4029-8b9d-52fd54314918	transferencia	12000	\N	\N	2026-12-09 22:38:01.294736-03	3e48deac-9672-4089-8718-47eedb8b61fb
c89b3948-297b-4b6e-9c8f-d8eecfb92f90	6f954856-a1c2-461a-827a-dd05afffce56	transferencia	10000	\N	\N	2026-12-09 22:44:34.109854-03	3e48deac-9672-4089-8718-47eedb8b61fb
55303800-b319-4070-8ae5-4eb4ccf92e3c	dcfec311-cf9a-40eb-bda8-e9b47cd13b8e	transferencia	22500	\N	\N	2026-12-09 22:56:55.676335-03	3e48deac-9672-4089-8718-47eedb8b61fb
31b90f02-3f65-45c8-b9d7-d2f8753b3afa	2b1e31c2-5b0b-4a78-a37c-8570d5a64300	efectivo	12000	20000	8000	2026-12-09 23:06:46.018088-03	3e48deac-9672-4089-8718-47eedb8b61fb
bf4b7f13-16d8-468e-9519-24555d500690	121df8c6-338c-4ac3-ba11-9f106f96af8a	efectivo	10000	20000	10000	2026-12-10 01:25:59.575201-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
e078676f-aa94-4dff-8df9-fc05eb777144	b65933bd-2828-46af-91cc-2243f4f51faf	efectivo	4000	4000	0	2026-12-10 01:29:03.024114-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
b6cb0988-cb66-4041-9a09-9332cfaa7bac	45fa89b7-ed47-4c23-924f-b690b42ce455	efectivo	10000	10000	0	2026-12-10 01:29:07.603733-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
bce8e2c9-4494-4df2-b265-a1626a1ee29e	d0a493ee-d6d5-48ab-b322-7846eb354798	efectivo	10000	10000	0	2026-12-10 01:47:01.505399-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
f76c0d4d-ab10-4f56-8814-55c1e7446622	c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	efectivo	12000	\N	\N	2026-12-10 22:10:09.143633-03	3e48deac-9672-4089-8718-47eedb8b61fb
020ea27e-6f44-4ad8-afb5-586edf11ebc0	c5bfb01c-ca5f-475c-8dad-b20c6e1b996b	transferencia	12000	\N	\N	2026-12-10 22:10:09.143633-03	3e48deac-9672-4089-8718-47eedb8b61fb
22e0336f-323b-48ce-9554-7d511631a23c	8540a30d-7344-44de-b8da-d1b3703c697a	efectivo	6000	6000	0	2026-12-10 22:15:45.429283-03	3e48deac-9672-4089-8718-47eedb8b61fb
8a7a4b45-db09-4f5f-9ae1-6c438449f471	01e17738-4812-4b47-8850-a0d3a1763424	efectivo	12000	12000	0	2026-12-10 23:17:31.07612-03	3e48deac-9672-4089-8718-47eedb8b61fb
32e72b3d-a356-4661-81bb-eac220e54321	15e8da6b-a952-4179-8bb1-1077b208d78a	efectivo	3000	3000	0	2026-12-10 23:48:34.212456-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
9a5d5e5f-042a-46b0-bb32-be4faf4af1d8	15e8da6b-a952-4179-8bb1-1077b208d78a	efectivo	-3000	\N	\N	2026-12-10 23:50:06.720475-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
59b9ec24-7f65-4653-9fa1-8bfc9e8b8392	8a6cddd4-5f0b-4e30-9fd3-2f074598184d	qr	3000	\N	\N	2026-12-11 00:00:04.135826-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
44a95c7d-9d34-447b-8484-966597b274e1	76521f71-7360-4560-a77e-dd8494d397b7	efectivo	5000	\N	\N	2026-12-11 00:28:57.60451-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
f5cab179-f931-4eac-9a19-a1a5e400b314	76521f71-7360-4560-a77e-dd8494d397b7	transferencia	5000	\N	\N	2026-12-11 00:28:57.60451-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
1f94d0f6-6f56-45ea-ab8e-21bbba2aceeb	e4495f64-59d2-48ff-aa66-cb268c1c7e02	transferencia	3500	\N	\N	2026-12-11 00:39:52.731551-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
6a8e9028-972c-4eff-a792-0d0111611cc7	9748f6e3-c96d-467c-92b5-7e8051c5d7f0	transferencia	3000	\N	\N	2026-12-11 21:44:09.219826-03	3e48deac-9672-4089-8718-47eedb8b61fb
ef1ae30d-8654-4819-937f-a6c475513177	e09010d3-f836-404e-8021-95b2b01c045c	efectivo	4000	4000	0	2026-12-11 22:13:15.385177-03	3e48deac-9672-4089-8718-47eedb8b61fb
10be4c88-b3bb-4e6e-a8e1-6e8d74602223	bd4fff78-4fa4-46e3-b372-f94e650b743d	efectivo	15000	\N	\N	2026-12-11 23:08:30.818754-03	3e48deac-9672-4089-8718-47eedb8b61fb
19e8af70-7941-496b-b6e7-1ece399fbaee	bd4fff78-4fa4-46e3-b372-f94e650b743d	transferencia	9996	\N	\N	2026-12-11 23:08:30.818754-03	3e48deac-9672-4089-8718-47eedb8b61fb
fcf77e49-880d-4bb3-ac20-2247b821e8a4	1ac6e6eb-9d7f-4e60-9b3e-4d1988e0dd98	efectivo	2500	2500	0	2026-12-11 23:09:31.097705-03	3e48deac-9672-4089-8718-47eedb8b61fb
fbd37257-0dc7-4a5e-ad65-f15e0ed2696e	dfd1db6d-9eff-4f70-8e91-743a27493d9e	transferencia	4000	\N	\N	2026-12-12 22:00:50.995971-03	3e48deac-9672-4089-8718-47eedb8b61fb
3dac52e5-65d8-408f-89bf-f2edbe6613fd	35c8e056-1d46-47dd-9856-c92dc93fe84d	transferencia	10000	\N	\N	2026-12-12 22:00:57.798286-03	3e48deac-9672-4089-8718-47eedb8b61fb
5d2433a3-1eac-4ba0-9306-d7b712824e97	74559d8f-5bea-448b-955e-f7a365f3635c	transferencia	27000	\N	\N	2026-12-12 22:25:21.00217-03	3e48deac-9672-4089-8718-47eedb8b61fb
87f6d208-f1b1-4e1f-a019-e8c9c73a36fc	eb3e4fb8-b2af-4a22-ae4b-782849b379e1	efectivo	12000	12000	0	2026-12-12 22:32:44.752272-03	3e48deac-9672-4089-8718-47eedb8b61fb
b6fe4491-aba9-4b60-adbb-5ff34d9e1840	bccd9e8e-0607-444e-be63-914cc665d551	transferencia	12000	\N	\N	2026-12-12 22:44:03.848024-03	3e48deac-9672-4089-8718-47eedb8b61fb
358e6b78-98a2-4955-a811-45327b957ed9	e477cb5f-6220-4a8f-bb7f-fab47c7301da	transferencia	12000	\N	\N	2026-12-12 23:00:30.130773-03	3e48deac-9672-4089-8718-47eedb8b61fb
9da7d196-e890-432c-9e53-eb1888daec93	06f4b7fc-a937-48a3-8e17-9854d92fac0b	efectivo	4000	4000	0	2026-12-12 23:29:15.99149-03	3e48deac-9672-4089-8718-47eedb8b61fb
1dc029b6-8236-49dd-9a17-ac373f5177fb	631b673c-532d-4c05-af20-2fd8b0522ed2	transferencia	18000	\N	\N	2026-12-13 21:02:01.196464-03	3e48deac-9672-4089-8718-47eedb8b61fb
eb5b8508-dce5-4c75-8010-ddbab65cf4de	32855c04-4111-45ae-b349-8b03fd8d69b3	transferencia	18000	\N	\N	2026-12-13 22:08:51.172615-03	3e48deac-9672-4089-8718-47eedb8b61fb
55178cfb-a683-4e27-ad56-99458ac46867	0e8e31bc-5bae-4b93-9736-720f5c6cfb8e	efectivo	19000	19000	0	2026-12-13 22:30:18.61373-03	3e48deac-9672-4089-8718-47eedb8b61fb
d1dd51da-1836-42a2-8708-1bd5f5d137e6	53c85d68-e74d-4cd2-aeb7-31bc8c8103b6	transferencia	12000	\N	\N	2026-12-13 22:43:37.596375-03	3e48deac-9672-4089-8718-47eedb8b61fb
607398d8-a87a-41ec-a947-36837c33bbd5	a8125829-6595-4eb9-b6a9-26d3739aa247	transferencia	4500	\N	\N	2026-12-13 22:43:49.043741-03	3e48deac-9672-4089-8718-47eedb8b61fb
f488970e-d875-4086-94bc-de6ddd3162ea	84d52609-3f10-4757-b186-310fc5275a58	efectivo	4500	4500	0	2026-12-13 22:48:38.697022-03	3e48deac-9672-4089-8718-47eedb8b61fb
6c46c884-c1d0-4fd2-b6b1-a29fce8d6c97	a065fa4d-631f-4a06-9b34-6c503b48a73b	transferencia	10000	\N	\N	2026-12-13 23:13:45.412254-03	3e48deac-9672-4089-8718-47eedb8b61fb
ed4d9523-50d0-4f3c-8fb3-0388b535cb1e	6251fe5c-3a42-4afe-a6df-dcbd0942eaf7	efectivo	17000	17000	0	2026-12-14 20:08:31.883746-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
412d98c0-aaa7-43ea-8a4c-7d7ff19af3f9	a61a5c2d-8c53-4c9f-a813-e6d5a1ff9680	efectivo	15000	15000	0	2026-12-14 20:08:43.979662-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
f0d9d16d-47e6-454b-aa84-ba4b7f4eb647	984f6385-c6d0-4b92-8c9e-b7ba62f01845	efectivo	9000	9000	0	2026-12-15 20:16:36.262986-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
8e02537e-82e8-40ec-a24a-f8f61844dd7d	c8fa324e-7578-4c25-a6bd-468dc872e9a6	efectivo	5000	5000	0	2026-12-15 21:08:16.494594-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
9ee6cfac-1b5b-47a2-9ee8-876181433e71	4fad658a-d053-4f79-b3aa-e69674008c67	transferencia	9000	\N	\N	2026-12-15 22:45:20.893532-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
abb955a2-68f7-4463-8ee8-254d8e3f700f	29012bd6-5a86-4b76-a19c-5e8c257fc5cf	transferencia	18000	\N	\N	2026-12-15 23:08:15.243515-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
b7ff16b3-2698-41f6-9ee8-ad22c024fcb4	9e42edb6-1332-4613-aad3-a37fd9e11a01	efectivo	24000	40000	16000	2026-12-15 23:22:01.096431-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
45b0e518-f89b-4851-a547-21497d002a55	b60880ca-6408-4bf7-bd39-1f6ba6d07fe2	efectivo	4000	4000	0	2026-12-15 23:25:05.926957-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
2b2c39f5-2bee-4e49-b853-da1cfc81beac	b38e781b-6f8e-4717-b2e1-22cdff2ec7bc	transferencia	12500	\N	\N	2026-12-15 23:39:50.907788-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
4644ae92-cdda-4947-a64f-e23421c52c45	ff973a9f-9e5c-4526-83da-5eff7bd94efd	transferencia	5000	\N	\N	2026-12-16 00:04:58.469658-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
789cde0b-5d25-46b3-a9de-0c43bda8c799	d5fd97f9-bfb9-47bd-8592-06da415d40a7	efectivo	12000	12000	0	2026-12-16 20:39:35.010785-03	3e48deac-9672-4089-8718-47eedb8b61fb
957662f1-10f9-4d8d-b76b-8f63a42b0467	6826efce-30da-40ad-97dd-104e75152c1e	transferencia	15000	\N	\N	2026-12-16 20:43:02.733653-03	3e48deac-9672-4089-8718-47eedb8b61fb
6b74da7f-2d8f-4965-b855-84ba524b74f3	0d25f596-33e1-4f9a-a64b-70c18f8a642f	transferencia	3000	\N	\N	2026-12-16 20:43:09.513362-03	3e48deac-9672-4089-8718-47eedb8b61fb
f259c07c-880f-4beb-a033-f71891443b94	72045ccd-4e77-44be-bc37-4b4eb0115143	transferencia	15996	\N	\N	2026-12-16 21:43:27.048757-03	3e48deac-9672-4089-8718-47eedb8b61fb
4bd4c51d-c907-4ca3-bb47-5d35fdf62429	b29b450c-9f8f-4229-add3-974058ff208f	transferencia	24000	\N	\N	2026-12-16 22:12:37.383437-03	3e48deac-9672-4089-8718-47eedb8b61fb
567ee1c7-2436-456c-930a-5ce56feeb33e	2135df51-18e6-4499-8427-3dfcf64c0a1e	efectivo	6500	\N	\N	2026-12-16 22:48:18.200333-03	3e48deac-9672-4089-8718-47eedb8b61fb
d3797d82-e416-4d28-b348-6c1d6750cfb8	2135df51-18e6-4499-8427-3dfcf64c0a1e	transferencia	2500	\N	\N	2026-12-16 22:48:18.200333-03	3e48deac-9672-4089-8718-47eedb8b61fb
666dc46a-4ea6-4bd8-82f2-57a27f7baa1e	43f82a76-37c7-43ce-a7d3-2b2e9a6b3cce	efectivo	15000	15000	0	2026-12-16 22:48:24.751615-03	3e48deac-9672-4089-8718-47eedb8b61fb
90154879-1ed4-44e6-a642-49276a3dca27	e237e7c4-eb0e-4b87-88ee-1cbd0879d4a7	transferencia	12000	\N	\N	2026-12-16 23:47:58.718072-03	3e48deac-9672-4089-8718-47eedb8b61fb
0bc694ee-68d0-4aaa-89b1-ac47671986b6	34c58b32-b96a-466b-8ffa-85d65784d2c1	efectivo	12000	12000	0	2026-12-17 22:08:14.271212-03	3e48deac-9672-4089-8718-47eedb8b61fb
672843c8-1f32-481f-8095-f22edde23c86	4077ea6e-0804-4f2a-bdfd-5f578684c073	efectivo	3498	3498	0	2026-12-17 22:08:18.605314-03	3e48deac-9672-4089-8718-47eedb8b61fb
81b6c870-9f03-4b3e-92e5-38deba602228	0b08c158-3bdc-432d-9c27-3e92d7854e4f	transferencia	19000	\N	\N	2026-12-17 22:18:04.225237-03	3e48deac-9672-4089-8718-47eedb8b61fb
7df46335-81fd-4453-8df3-7e9465b309b6	7014df08-f643-4ae7-8c83-ec461936ae69	transferencia	12000	\N	\N	2026-12-17 23:42:18.172025-03	3e48deac-9672-4089-8718-47eedb8b61fb
129c9ea9-349f-40a6-8377-c52ff3f2898f	ff5c0ade-fdb6-4ba2-b35f-a9ee52c7ce98	transferencia	9000	\N	\N	2026-12-18 00:02:58.376703-03	3e48deac-9672-4089-8718-47eedb8b61fb
8b276583-4183-48e7-9b7a-daf05c41c8f1	d8f974eb-03b6-473c-a9e3-55cb3293577f	efectivo	15000	15000	0	2026-12-18 21:06:16.458198-03	3e48deac-9672-4089-8718-47eedb8b61fb
e5fe1d1a-23b5-4002-98d1-5202bc50476e	29289eca-0f95-4ce5-b9f7-d67b4bcccd8c	transferencia	9000	\N	\N	2026-12-18 22:03:32.190762-03	3e48deac-9672-4089-8718-47eedb8b61fb
37dd9409-0c9c-447a-a720-7fa155bbc065	74f899d7-ed10-450e-a459-352324fa8c33	transferencia	15000	\N	\N	2026-12-18 22:03:36.609538-03	3e48deac-9672-4089-8718-47eedb8b61fb
e4f1e408-5c8a-4d31-bf71-fe9028381b41	a1de9e0f-6ec0-4d07-a671-167ee1b46099	transferencia	12000	\N	\N	2026-12-18 22:05:08.217629-03	3e48deac-9672-4089-8718-47eedb8b61fb
8f2d245e-d460-4a7a-a89c-60b290ed4196	17a03d6f-dea4-4afc-9bcc-efab8cc5ff8e	transferencia	60000	\N	\N	2026-12-18 22:05:15.458509-03	3e48deac-9672-4089-8718-47eedb8b61fb
594f504b-3966-46a2-bba6-0b7ff9910892	b8d72463-c0a6-4c71-a27b-1218a2336174	transferencia	9000	\N	\N	2026-12-18 22:05:44.572798-03	3e48deac-9672-4089-8718-47eedb8b61fb
f70ccf7f-c654-4846-98cb-fe9cbf0e5ccb	1494273c-e721-4b77-94de-bf96739572bd	transferencia	18000	\N	\N	2026-12-18 22:12:48.160469-03	3e48deac-9672-4089-8718-47eedb8b61fb
9947db28-dec5-40d3-88d7-edfb0f5800d2	9a6b1f89-10da-4d38-ad5a-5fd844646cd1	efectivo	9000	9000	0	2026-12-19 00:35:42.971248-03	3e48deac-9672-4089-8718-47eedb8b61fb
92c3e888-52fd-4dab-988e-4cd1e16358ab	c2b4c007-3d56-4e2d-a114-e5fcfa8a9138	transferencia	27996	\N	\N	2026-12-19 21:32:31.365265-03	3e48deac-9672-4089-8718-47eedb8b61fb
7a6167a7-ea12-4a66-a8f9-3881eb297684	fd2e45e1-8c1c-4c4b-a7c5-bae28f034acc	transferencia	10000	\N	\N	2026-12-19 21:32:36.49576-03	3e48deac-9672-4089-8718-47eedb8b61fb
af2b79dc-8418-4416-b187-4e6200db2b89	44169c15-1246-4da5-aeb9-2d02d999ca8a	efectivo	12000	12000	0	2026-12-19 21:58:30.059354-03	3e48deac-9672-4089-8718-47eedb8b61fb
524980d9-e55e-49a5-8551-e5eba18f9f1e	06f5b063-5e60-4752-b75a-b487c3a2f48a	transferencia	9000	\N	\N	2026-12-19 23:21:34.179607-03	3e48deac-9672-4089-8718-47eedb8b61fb
86d5c753-b4dc-4f28-a22c-bf608209a425	27f81893-fd5f-4887-a28d-755ab79af0ae	efectivo	4000	4000	0	2026-12-20 00:31:27.909103-03	3e48deac-9672-4089-8718-47eedb8b61fb
07eae478-4277-4121-8b98-8f70ade73cfe	f155fc88-e153-44ce-8a0d-1f9e192a8137	efectivo	27996	28000	4	2026-12-20 23:02:40.045779-03	3e48deac-9672-4089-8718-47eedb8b61fb
47b46d13-b96e-4152-9bda-92167e831763	0a97f7c8-016c-4e82-8ca6-410bf0e171a4	transferencia	18000	\N	\N	2026-12-20 23:02:44.931083-03	3e48deac-9672-4089-8718-47eedb8b61fb
c2c4238f-4ec3-4b88-83a3-79ff72df908c	ad692239-4691-43bd-973a-ec236fcb75e0	efectivo	12000	12000	0	2026-12-20 23:34:34.565396-03	3e48deac-9672-4089-8718-47eedb8b61fb
f04edff2-fe1d-42a5-9f62-6ec5ba424fce	a785b7bd-7b15-41ec-afc0-7e024318734f	efectivo	4000	4000	0	2026-12-20 23:50:02.64036-03	3e48deac-9672-4089-8718-47eedb8b61fb
7c3dd6b3-1d92-4e48-93fc-ce9cc8a6d1f4	792f3d7a-db7d-48d9-be62-54f5a4950a7a	efectivo	10000	10000	0	2026-12-21 00:23:40.518845-03	3e48deac-9672-4089-8718-47eedb8b61fb
888eb5ea-faa2-4b9b-9cdf-2ee85de17ce5	c8e6283c-11c6-41c7-be5e-076e8576b53e	transferencia	6000	\N	\N	2026-12-21 00:41:59.723386-03	3e48deac-9672-4089-8718-47eedb8b61fb
9961862e-0032-409a-b72d-17af5ac516fd	5b617b83-a026-4355-9e12-9d7adaa81c98	efectivo	15000	15000	0	2026-12-21 00:52:02.031697-03	3e48deac-9672-4089-8718-47eedb8b61fb
fc09563a-17b4-48f7-8e91-4c01d26b4c89	6097f2cf-7196-4dd5-9613-e62f57634400	efectivo	10000	10000	0	2026-12-21 18:08:05.852594-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
850b17f6-7421-449b-88d7-73097c677879	6097f2cf-7196-4dd5-9613-e62f57634400	efectivo	-10000	\N	\N	2026-12-21 18:08:07.608267-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
3f46bf80-005c-480d-9919-2f60ee2a20a9	cda51249-dad6-46c9-80e2-3452f374d4ab	transferencia	15000	\N	\N	2026-12-22 21:51:37.022049-03	3e48deac-9672-4089-8718-47eedb8b61fb
2060e5fb-63b6-4c9b-a322-44a394d5aa5f	62e810b2-36b7-4e44-a0bc-987c90df16b9	transferencia	10000	\N	\N	2026-12-22 22:18:42.896179-03	3e48deac-9672-4089-8718-47eedb8b61fb
63bf71b6-f5e9-4554-a11f-edef2cf65332	dbdd3ae2-57ef-4f3e-b08e-f3aa3e9522f3	efectivo	27000	27000	0	2026-12-22 22:57:10.018446-03	3e48deac-9672-4089-8718-47eedb8b61fb
6a1e9c77-269c-4a04-ad87-3e3a200708ea	cdc58ffe-e13a-46eb-85e9-a0e8675d8def	efectivo	31996	32000	4	2026-12-22 23:17:07.333354-03	3e48deac-9672-4089-8718-47eedb8b61fb
9b9ea9b2-8e4a-4c53-955d-767b09e195f9	df2a9d64-a4a4-4e3d-928e-05954d05a44c	transferencia	15000	\N	\N	2026-12-22 23:18:56.291179-03	3e48deac-9672-4089-8718-47eedb8b61fb
84f98f28-09ef-4217-b5cf-b4ab9440709d	8dcf6e63-58ed-42dd-b042-d3bd30c816e0	transferencia	14500	\N	\N	2026-12-22 23:19:00.410237-03	3e48deac-9672-4089-8718-47eedb8b61fb
33b3294d-6588-439e-b0c2-3122431c0cc8	7a1b5766-f8c0-4ab0-90fd-3960e7c8df06	transferencia	15000	\N	\N	2026-12-23 22:59:50.437423-03	3e48deac-9672-4089-8718-47eedb8b61fb
761d6ac3-7d76-4ef4-9bb3-d353a29fd35f	83b8c717-a654-41f6-b78e-ccbf58cb72df	efectivo	12000	12000	0	2026-12-23 23:30:34.946435-03	3e48deac-9672-4089-8718-47eedb8b61fb
9f468b73-6fa2-4c12-a035-8fd3d84f367d	c2417df9-4981-44d6-8c8c-855e7a1ccfeb	efectivo	12000	12000	0	2026-12-23 23:30:39.490081-03	3e48deac-9672-4089-8718-47eedb8b61fb
8a481164-eec2-4570-8f0c-edceb32cf2ef	a9ac46b3-42cc-44d8-896c-2e35c53cd89c	efectivo	12000	12000	0	2026-12-23 23:58:11.697652-03	3e48deac-9672-4089-8718-47eedb8b61fb
2419b653-33bf-4d21-acad-0c64e068cd3e	c71f5917-4a9a-47b6-911d-0e3ab0768dbc	efectivo	8000	8000	0	2026-12-23 23:58:15.337684-03	3e48deac-9672-4089-8718-47eedb8b61fb
47e71ec7-b4e3-446e-bded-a7f213d09293	eacf5fb1-0445-4613-9185-2313f088a6b1	efectivo	4000	4000	0	2026-12-25 20:18:25.194419-03	3e48deac-9672-4089-8718-47eedb8b61fb
2677321d-731c-4371-8bed-32f55d3cfdfd	aaff855f-2af3-4b05-a816-ed80f26e845d	efectivo	5000	5000	0	2026-12-25 20:30:33.403309-03	3e48deac-9672-4089-8718-47eedb8b61fb
877d2634-a574-4b91-a611-0b7e8ce0d24d	8bc33ab7-81fa-4aa5-8e4e-038974cdddb9	transferencia	15000	\N	\N	2026-12-25 21:56:07.048362-03	3e48deac-9672-4089-8718-47eedb8b61fb
e8c1a46e-d386-4c35-acd8-fddf02e6af0a	853d97ac-c94a-4a73-81ef-d82bd146a48d	transferencia	5000	\N	\N	2026-12-25 22:21:17.918007-03	3e48deac-9672-4089-8718-47eedb8b61fb
6ee9fc39-439f-44b3-b731-9afc3ac2bb97	37639975-4bc8-408b-8e7e-aa69de855731	efectivo	14000	14000	0	2026-12-25 22:21:23.840853-03	3e48deac-9672-4089-8718-47eedb8b61fb
a0df1a18-05b6-4f02-a9fb-da22b1aa7ee1	8ee424ec-ee8d-404d-854a-cc528a2226b0	transferencia	30000	\N	\N	2026-12-25 23:01:07.485646-03	3e48deac-9672-4089-8718-47eedb8b61fb
27bfd791-0f54-4fb2-816e-d79e2b20b864	41a6f1e0-7ccf-4c93-b24d-d69bc1edfb96	transferencia	21000	\N	\N	2026-12-25 23:01:14.265693-03	3e48deac-9672-4089-8718-47eedb8b61fb
9ec79d06-b7b8-45d1-879b-245183a0fa76	aa2ef756-67c7-40ed-8dc3-a8ed1ce5028b	transferencia	32000	\N	\N	2026-12-25 23:11:27.198377-03	3e48deac-9672-4089-8718-47eedb8b61fb
c8cc380b-3e8b-40d7-ac19-c5a1c6d72b8d	7c4baaeb-b233-4b9a-a261-24478ee4d263	transferencia	15000	\N	\N	2026-12-25 23:36:01.390353-03	3e48deac-9672-4089-8718-47eedb8b61fb
1184f63b-3c76-4244-8417-b5b5b7b93083	7c58fc19-3f86-47e0-a67f-b37ab086c92e	transferencia	22000	\N	\N	2026-12-25 23:52:47.508663-03	3e48deac-9672-4089-8718-47eedb8b61fb
786cdd49-c032-412a-a843-7ff32858fce4	167e46fb-77ce-49e1-b1c2-6722dac52b93	efectivo	5000	5000	0	2026-12-26 01:01:57.326347-03	3e48deac-9672-4089-8718-47eedb8b61fb
0213113d-f3df-4d70-ba0e-a0162944bc8b	4233bddc-5e66-4008-8a25-84e02b24d5e3	transferencia	12000	\N	\N	2026-12-26 23:40:23.500718-03	3e48deac-9672-4089-8718-47eedb8b61fb
806a818d-9c6b-46a5-9ed7-d5e6969a1ffa	b1288ec7-c3a9-4a52-be0a-91bd358a2c0e	efectivo	5000	5000	0	2026-12-26 23:42:22.294487-03	3e48deac-9672-4089-8718-47eedb8b61fb
149ce245-4eea-4f58-971f-05d6efc62c61	d636184e-5046-4c1e-b3c9-ac973f8b29b9	efectivo	6000	\N	\N	2026-12-27 00:18:54.701907-03	3e48deac-9672-4089-8718-47eedb8b61fb
d0827543-244c-44f2-ab33-b21ce571bb65	d636184e-5046-4c1e-b3c9-ac973f8b29b9	transferencia	6000	\N	\N	2026-12-27 00:18:54.701907-03	3e48deac-9672-4089-8718-47eedb8b61fb
4a3e2799-9a46-4656-bee3-268de7743a06	5fc5d8d8-a5fd-4415-8806-c3c1ae88784f	efectivo	20000	20000	0	2026-12-27 22:05:10.501002-03	3e48deac-9672-4089-8718-47eedb8b61fb
937501a8-6094-4628-a8d4-2efc213b2cff	fc19bb61-0b56-4bae-8faa-cdbca8015cce	transferencia	15000	\N	\N	2026-12-27 22:07:47.972812-03	3e48deac-9672-4089-8718-47eedb8b61fb
2353b1d7-f9c9-4dee-85c6-44dab3c8d029	a39416d9-3bfb-47b9-9afa-c98248d98552	transferencia	31500	\N	\N	2026-12-27 22:26:58.416034-03	3e48deac-9672-4089-8718-47eedb8b61fb
b51b8378-5487-4c26-988b-0372695ada1c	eb3ecd98-9fa0-456f-b828-e35fd0ddcdaf	transferencia	9000	\N	\N	2026-12-27 22:40:56.831433-03	3e48deac-9672-4089-8718-47eedb8b61fb
40a851d5-d32f-44ee-a793-14455b811716	a0f87313-d73d-4998-8e75-43cc2e2ff842	transferencia	22500	\N	\N	2026-12-27 22:43:31.252801-03	3e48deac-9672-4089-8718-47eedb8b61fb
97a12d7b-ec7c-46d8-84fa-db0683cf4c30	1fa430d4-564e-464c-a9c9-13fb04f8f605	efectivo	15000	15000	0	2026-12-27 22:59:27.761567-03	3e48deac-9672-4089-8718-47eedb8b61fb
8aa45d1e-ae83-4319-a548-fcbd6b4e25dc	1d447fed-a634-4bc1-9700-eeb9e362bced	transferencia	3000	\N	\N	2026-12-27 22:59:47.761523-03	3e48deac-9672-4089-8718-47eedb8b61fb
dc70b26c-c2dc-41ec-8c10-e4fe7b080d04	ec77a92f-6a2f-415f-9e9f-3752816b6c78	efectivo	12000	12000	0	2026-12-29 21:01:19.258375-03	3e48deac-9672-4089-8718-47eedb8b61fb
615e8b58-cc16-4c06-9ae7-6ad0fdad0351	4a8c1620-823a-4ab5-81cd-7f6ba45c443c	transferencia	14000	\N	\N	2026-12-29 21:50:00.507194-03	3e48deac-9672-4089-8718-47eedb8b61fb
65c9ca87-e6bc-491f-8df4-1b42d7f304fb	b10f03d7-6794-425c-8d46-9a8068b26a74	efectivo	15000	15000	0	2026-12-29 22:30:56.884506-03	3e48deac-9672-4089-8718-47eedb8b61fb
58b32400-dd01-42f8-a402-9f4491dd6030	2d22f628-2415-4587-813a-94c368eabd34	efectivo	8100	8100	0	2026-12-29 22:32:28.215484-03	3e48deac-9672-4089-8718-47eedb8b61fb
5beb7797-99c0-41e0-bee4-5d89b31cd7de	8b68c75e-6abe-4fe7-8e6c-4350f3cb7e43	efectivo	4500	4500	0	2026-12-29 22:32:34.685603-03	3e48deac-9672-4089-8718-47eedb8b61fb
c18d4d5f-2bda-4298-bd65-e3d8d1de5cba	ee93ff63-602c-4b31-b6d2-d3ee5f2e90d7	efectivo	7500	7500	0	2026-12-29 23:24:07.222429-03	3e48deac-9672-4089-8718-47eedb8b61fb
59ce5859-1146-499e-9723-afa070e11bb0	485da9a6-9716-4746-a0f5-f576e557bfd4	efectivo	15000	15000	0	2026-12-30 22:26:27.716735-03	3e48deac-9672-4089-8718-47eedb8b61fb
a860a366-5c5e-45d9-b6d4-6cfb256fe85e	76037859-fd7c-47ab-8ed7-8e01fd7ea015	transferencia	9000	\N	\N	2026-12-30 22:35:26.071496-03	3e48deac-9672-4089-8718-47eedb8b61fb
ebe1da9a-99b9-4cf5-a45d-95615e419f3b	ceb68af2-bddc-4ed0-b4a1-d766224c2a41	efectivo	14500	14500	0	2026-12-30 22:35:34.892512-03	3e48deac-9672-4089-8718-47eedb8b61fb
62ad8ba2-7c85-4c94-b9e9-571507627589	e58195d6-2ad2-491b-8655-5987ffe25547	transferencia	12000	\N	\N	2026-12-30 22:47:00.411986-03	3e48deac-9672-4089-8718-47eedb8b61fb
63eedb7b-d52d-46fd-8e8b-4b90dcc62acd	c0dfafa1-4434-45f2-b54b-78cb82324d01	efectivo	10000	10000	0	2026-12-30 23:10:16.107724-03	3e48deac-9672-4089-8718-47eedb8b61fb
a7b414a9-bfd1-45c7-92ac-b5a3f40d1017	8a55af92-834d-4a75-afa2-f643690b7670	transferencia	18000	\N	\N	2027-01-01 21:35:45.396131-03	3e48deac-9672-4089-8718-47eedb8b61fb
e5808604-7233-464a-8458-e9d94f1c213d	407a91bd-2029-4373-ae60-e074b73d19b3	efectivo	10000	10000	0	2027-01-01 21:37:19.331262-03	3e48deac-9672-4089-8718-47eedb8b61fb
325c468a-446f-4663-b877-6d894c1d581c	8c3e7a2a-1d45-4cee-a61b-0bba1f375107	transferencia	18000	\N	\N	2027-01-01 21:53:54.783648-03	3e48deac-9672-4089-8718-47eedb8b61fb
b2e0c9ea-8ab5-44a8-a8cb-7654c1ac8505	ba14054f-f94a-48a1-9ddd-79735c84cd9c	transferencia	18000	\N	\N	2027-01-01 22:30:20.638562-03	3e48deac-9672-4089-8718-47eedb8b61fb
8d66e509-3bf5-4fbd-8a39-49565cbe29dd	32df829c-fe5b-4d5b-8ce2-a4d528a828e2	transferencia	20500	\N	\N	2027-01-01 22:41:49.597054-03	3e48deac-9672-4089-8718-47eedb8b61fb
19022a19-ad2b-48ac-bcd8-4303ae8a5077	b9235a99-026b-4071-8528-4ef16ed3ec99	transferencia	24000	\N	\N	2027-01-01 23:01:30.543666-03	3e48deac-9672-4089-8718-47eedb8b61fb
a93259df-d918-4721-bee7-b50018cad926	1a2611af-29cd-4481-83b5-b20562e3821a	transferencia	15000	\N	\N	2027-01-01 23:15:01.95027-03	3e48deac-9672-4089-8718-47eedb8b61fb
84570ebd-2061-4af0-a53c-74781e7ea528	f29ba5c9-00c4-40a7-8e00-3c22edf2fbc0	transferencia	14000	\N	\N	2027-01-01 23:24:27.158133-03	3e48deac-9672-4089-8718-47eedb8b61fb
1665f0f6-b468-43cd-8274-326cb40e6c2c	22ce989b-aeb7-4609-834d-533cae1d5a4d	transferencia	10000	\N	\N	2027-01-01 23:24:39.650188-03	3e48deac-9672-4089-8718-47eedb8b61fb
3f39963f-bba6-401b-a54c-8472468b8e76	39a360f3-0077-4dde-a09f-a55e34025c14	transferencia	8500	\N	\N	2027-01-01 23:46:29.857992-03	3e48deac-9672-4089-8718-47eedb8b61fb
\.


--
-- Data for Name: promo_lines; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.promo_lines (promo_id, menu_item_id, qty) FROM stdin;
94601575-bf18-4013-8b1b-3d284baf1dbb	994bdcc1-f71b-4d56-b789-8e2afc3791a7	1
94601575-bf18-4013-8b1b-3d284baf1dbb	df33e36a-51ce-4188-84a1-b78c448958b8	2
fae858c3-1b67-4fc0-ac8e-c6fc36f8eb62	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	1
f01c87da-4a28-4367-91eb-af5b47551826	0dd915ee-731a-4501-864c-84e94e349a3f	1
b3545d8f-f3f4-4bfa-839a-f1205f17ddac	0dd915ee-731a-4501-864c-84e94e349a3f	2
f785d326-8e0b-4b3d-b959-0cf9f54a74df	df33e36a-51ce-4188-84a1-b78c448958b8	2
0543f0cf-f665-44b1-8830-dc8760ed982d	a55c1d5a-b00e-42fd-8789-2c7f1846db5e	12
f84e1177-8dc1-4fd4-a3d2-c9089c4fe1c3	7d61921c-9b79-4e80-b200-e1952c6d0a7f	12
1906d2a4-30ec-453a-b296-2c70a32f6a5f	fc1ca9da-879c-4e24-bcaf-6beeaa353d52	12
6172e63f-b189-4004-97d3-25b4e5377961	87f3696e-0486-491d-a100-2699af30db74	2
a47560d1-f194-413a-8594-6189e8592238	21ffda7b-de23-4e69-ad45-daff5d44050e	2
63b22202-bab9-4fd3-b49d-fd6c77dba6ba	ffe57230-f715-48a8-8ba9-e60892ca79e8	2
b9b2f104-706e-4669-a7fb-2358775e4906	ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	2
17b7a9c1-36c2-4d7d-9a26-b24778a41730	0dd915ee-731a-4501-864c-84e94e349a3f	1
17b7a9c1-36c2-4d7d-9a26-b24778a41730	c415e7c5-f88c-4134-a009-1572b475597a	1
\.


--
-- Data for Name: recipe_lines; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.recipe_lines (menu_item_id, ingredient_id, qty) FROM stdin;
33333333-3333-4333-8333-000000000001	22222222-2222-4222-8222-000000000001	1.000
33333333-3333-4333-8333-000000000001	22222222-2222-4222-8222-000000000002	120.000
33333333-3333-4333-8333-000000000001	22222222-2222-4222-8222-000000000003	30.000
33333333-3333-4333-8333-000000000001	22222222-2222-4222-8222-000000000004	20.000
33333333-3333-4333-8333-000000000001	22222222-2222-4222-8222-000000000005	30.000
33333333-3333-4333-8333-000000000001	22222222-2222-4222-8222-000000000006	20.000
33333333-3333-4333-8333-000000000002	22222222-2222-4222-8222-000000000001	1.000
33333333-3333-4333-8333-000000000002	22222222-2222-4222-8222-000000000002	240.000
33333333-3333-4333-8333-000000000002	22222222-2222-4222-8222-000000000003	30.000
33333333-3333-4333-8333-000000000003	22222222-2222-4222-8222-000000000001	1.000
33333333-3333-4333-8333-000000000003	22222222-2222-4222-8222-000000000002	120.000
33333333-3333-4333-8333-000000000003	22222222-2222-4222-8222-000000000003	30.000
33333333-3333-4333-8333-000000000003	22222222-2222-4222-8222-000000000007	30.000
33333333-3333-4333-8333-000000000004	22222222-2222-4222-8222-000000000001	1.000
33333333-3333-4333-8333-000000000004	22222222-2222-4222-8222-000000000008	1.000
33333333-3333-4333-8333-000000000004	22222222-2222-4222-8222-000000000003	30.000
33333333-3333-4333-8333-000000000004	22222222-2222-4222-8222-000000000004	20.000
33333333-3333-4333-8333-000000000004	22222222-2222-4222-8222-000000000005	30.000
33333333-3333-4333-8333-000000000005	22222222-2222-4222-8222-000000000001	1.000
33333333-3333-4333-8333-000000000005	22222222-2222-4222-8222-000000000002	120.000
33333333-3333-4333-8333-000000000005	22222222-2222-4222-8222-000000000009	30.000
33333333-3333-4333-8333-000000000005	22222222-2222-4222-8222-000000000006	20.000
33333333-3333-4333-8333-000000000005	22222222-2222-4222-8222-000000000003	30.000
33333333-3333-4333-8333-000000000006	22222222-2222-4222-8222-000000000001	1.000
33333333-3333-4333-8333-000000000006	22222222-2222-4222-8222-000000000002	120.000
33333333-3333-4333-8333-000000000006	22222222-2222-4222-8222-000000000007	30.000
33333333-3333-4333-8333-000000000006	22222222-2222-4222-8222-000000000008	1.000
33333333-3333-4333-8333-000000000006	22222222-2222-4222-8222-000000000003	30.000
33333333-3333-4333-8333-000000000007	22222222-2222-4222-8222-00000000000a	300.000
33333333-3333-4333-8333-000000000008	22222222-2222-4222-8222-000000000006	150.000
33333333-3333-4333-8333-000000000009	22222222-2222-4222-8222-00000000000b	1.000
33333333-3333-4333-8333-00000000000a	22222222-2222-4222-8222-00000000000c	1.000
0a096170-b4e6-40cd-9172-39cdb5a1e8c9	6e3b019f-5f5c-4135-a018-a51e505ea4d3	250.000
0a096170-b4e6-40cd-9172-39cdb5a1e8c9	66d61671-bada-4fbb-a492-a82d2e39d917	100.000
0a096170-b4e6-40cd-9172-39cdb5a1e8c9	d0c92ffa-ce66-458c-8adc-2857a898ae1b	20.000
0a096170-b4e6-40cd-9172-39cdb5a1e8c9	0bb48bbb-8250-4a10-9764-4ab4ec23ef5a	1.000
ffe57230-f715-48a8-8ba9-e60892ca79e8	b5a686e1-c9d6-4dc2-990e-9004184dce6e	1.000
ffe57230-f715-48a8-8ba9-e60892ca79e8	0309a102-05ed-42ac-9f96-54133747bd12	1.000
ffe57230-f715-48a8-8ba9-e60892ca79e8	eb7c4cf1-14aa-4919-abe9-0fcccfd58087	40.000
ffe57230-f715-48a8-8ba9-e60892ca79e8	287ac188-ab62-4133-8cb8-1fe5c2ba81c6	40.000
ffe57230-f715-48a8-8ba9-e60892ca79e8	51bcfd37-35db-4111-b763-c990af473ed5	1.000
ffe57230-f715-48a8-8ba9-e60892ca79e8	8c9017b1-93b4-4696-b334-d2dc5ac9ede3	1.000
6f27c336-f43b-4639-a440-5dbfa9434ea9	d442a5bb-0225-4703-841f-55a158ddd7d1	1000.000
61ae9ff9-37a3-47cb-a87a-2bd8a8306f59	bcd88db0-50dc-4212-b198-8a3485f2463b	1000.000
802ebc33-1123-4df5-81cd-42bfb009b28a	0bc17d8a-ba4e-4228-88f1-49dcdcb85d9a	1000.000
ffe57230-f715-48a8-8ba9-e60892ca79e8	74b00c93-0505-4c7a-8207-55aee5f9baf5	1.000
ffe57230-f715-48a8-8ba9-e60892ca79e8	8a2f7b63-e1a7-40c3-8a97-ba003a78f7c5	20.000
b7b80e7c-d3d5-4e0b-a480-4daf23bcc39e	d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5	30.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	51bcfd37-35db-4111-b763-c990af473ed5	1.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	d1f888c1-c1f5-4aa6-9ef7-631f94bb93a1	1.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	2bb4fde0-dfc8-4fa3-92b9-d232412642a7	1.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	ae548a63-9f92-49f3-835d-416ff63e3454	50.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	1.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5	80.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba	30.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	3c142107-8b41-4e33-9b30-380e2073b9b5	50.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	80212a72-af92-4cd5-92bd-09165f651f94	1.000
8bf1b8bb-59e7-4c96-a18d-fb2307594c9e	8c9017b1-93b4-4696-b334-d2dc5ac9ede3	1.000
eeaf067b-8bf9-4fc3-937b-2c75f9bb7e0d	13eab501-683c-4421-94b9-e620199e41e1	1.000
87f3696e-0486-491d-a100-2699af30db74	51bcfd37-35db-4111-b763-c990af473ed5	1.000
87f3696e-0486-491d-a100-2699af30db74	479645fe-65f3-466a-8125-37a1c33b79fd	1.000
87f3696e-0486-491d-a100-2699af30db74	2bb4fde0-dfc8-4fa3-92b9-d232412642a7	1.000
87f3696e-0486-491d-a100-2699af30db74	ae548a63-9f92-49f3-835d-416ff63e3454	50.000
87f3696e-0486-491d-a100-2699af30db74	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	1.000
87f3696e-0486-491d-a100-2699af30db74	d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5	80.000
87f3696e-0486-491d-a100-2699af30db74	ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba	30.000
87f3696e-0486-491d-a100-2699af30db74	3c142107-8b41-4e33-9b30-380e2073b9b5	50.000
0dd915ee-731a-4501-864c-84e94e349a3f	35a64e9b-02f9-4038-8f07-13f20cff2451	8.000
0dd915ee-731a-4501-864c-84e94e349a3f	ccfd91fb-ca81-440d-bf5b-00c92149cdb6	100.000
0dd915ee-731a-4501-864c-84e94e349a3f	4b2282dd-7af3-435f-90c9-26581b9cf2e7	1.000
0dd915ee-731a-4501-864c-84e94e349a3f	189f4e09-11b2-4b66-a1e7-8e21922f04e9	1.000
0dd915ee-731a-4501-864c-84e94e349a3f	b4e212cb-1bb5-4d77-8bed-f0aa40369313	250.000
0dd915ee-731a-4501-864c-84e94e349a3f	80212a72-af92-4cd5-92bd-09165f651f94	1.000
caabb037-f997-42b0-806d-1a1164fb1c32	35a64e9b-02f9-4038-8f07-13f20cff2451	8.000
caabb037-f997-42b0-806d-1a1164fb1c32	189f4e09-11b2-4b66-a1e7-8e21922f04e9	1.000
caabb037-f997-42b0-806d-1a1164fb1c32	287ac188-ab62-4133-8cb8-1fe5c2ba81c6	150.000
caabb037-f997-42b0-806d-1a1164fb1c32	ccfd91fb-ca81-440d-bf5b-00c92149cdb6	100.000
caabb037-f997-42b0-806d-1a1164fb1c32	b4e212cb-1bb5-4d77-8bed-f0aa40369313	250.000
caabb037-f997-42b0-806d-1a1164fb1c32	4b2282dd-7af3-435f-90c9-26581b9cf2e7	1.000
caabb037-f997-42b0-806d-1a1164fb1c32	80212a72-af92-4cd5-92bd-09165f651f94	1.000
b351b284-9874-47a9-8805-451b10dc74bb	35a64e9b-02f9-4038-8f07-13f20cff2451	8.000
b351b284-9874-47a9-8805-451b10dc74bb	4b2282dd-7af3-435f-90c9-26581b9cf2e7	1.000
b351b284-9874-47a9-8805-451b10dc74bb	189f4e09-11b2-4b66-a1e7-8e21922f04e9	1.000
b351b284-9874-47a9-8805-451b10dc74bb	ccfd91fb-ca81-440d-bf5b-00c92149cdb6	100.000
b351b284-9874-47a9-8805-451b10dc74bb	3c142107-8b41-4e33-9b30-380e2073b9b5	100.000
b351b284-9874-47a9-8805-451b10dc74bb	b4e212cb-1bb5-4d77-8bed-f0aa40369313	250.000
b351b284-9874-47a9-8805-451b10dc74bb	80212a72-af92-4cd5-92bd-09165f651f94	1.000
87f3696e-0486-491d-a100-2699af30db74	80212a72-af92-4cd5-92bd-09165f651f94	1.000
87f3696e-0486-491d-a100-2699af30db74	8c9017b1-93b4-4696-b334-d2dc5ac9ede3	1.000
21ffda7b-de23-4e69-ad45-daff5d44050e	51bcfd37-35db-4111-b763-c990af473ed5	1.000
21ffda7b-de23-4e69-ad45-daff5d44050e	2bb4fde0-dfc8-4fa3-92b9-d232412642a7	1.000
21ffda7b-de23-4e69-ad45-daff5d44050e	97907cbe-a9e2-4051-be92-a695d7b91a69	1.000
21ffda7b-de23-4e69-ad45-daff5d44050e	ae548a63-9f92-49f3-835d-416ff63e3454	50.000
21ffda7b-de23-4e69-ad45-daff5d44050e	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	1.000
21ffda7b-de23-4e69-ad45-daff5d44050e	d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5	80.000
21ffda7b-de23-4e69-ad45-daff5d44050e	3c142107-8b41-4e33-9b30-380e2073b9b5	30.000
21ffda7b-de23-4e69-ad45-daff5d44050e	ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba	50.000
21ffda7b-de23-4e69-ad45-daff5d44050e	80212a72-af92-4cd5-92bd-09165f651f94	1.000
21ffda7b-de23-4e69-ad45-daff5d44050e	8c9017b1-93b4-4696-b334-d2dc5ac9ede3	1.000
994bdcc1-f71b-4d56-b789-8e2afc3791a7	71c2dae3-faaa-4956-b545-9a656ce19abd	120.000
994bdcc1-f71b-4d56-b789-8e2afc3791a7	8cc78a27-19c4-456f-a642-03aebccf6c49	1.000
58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	71c2dae3-faaa-4956-b545-9a656ce19abd	150.000
58f44e3d-51f9-4ae7-8b7a-ac5b7308929b	8cc78a27-19c4-456f-a642-03aebccf6c49	1.000
df33e36a-51ce-4188-84a1-b78c448958b8	51bcfd37-35db-4111-b763-c990af473ed5	1.000
df33e36a-51ce-4188-84a1-b78c448958b8	b5a686e1-c9d6-4dc2-990e-9004184dce6e	1.000
df33e36a-51ce-4188-84a1-b78c448958b8	0309a102-05ed-42ac-9f96-54133747bd12	1.000
df33e36a-51ce-4188-84a1-b78c448958b8	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	1.000
df33e36a-51ce-4188-84a1-b78c448958b8	ae548a63-9f92-49f3-835d-416ff63e3454	50.000
df33e36a-51ce-4188-84a1-b78c448958b8	d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5	50.000
df33e36a-51ce-4188-84a1-b78c448958b8	3c142107-8b41-4e33-9b30-380e2073b9b5	40.000
df33e36a-51ce-4188-84a1-b78c448958b8	ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba	40.000
df33e36a-51ce-4188-84a1-b78c448958b8	8c9017b1-93b4-4696-b334-d2dc5ac9ede3	1.000
df33e36a-51ce-4188-84a1-b78c448958b8	74b00c93-0505-4c7a-8207-55aee5f9baf5	1.000
a00744fa-6e51-4114-b2a5-0d426ac00d97	b5a686e1-c9d6-4dc2-990e-9004184dce6e	1.000
7d61921c-9b79-4e80-b200-e1952c6d0a7f	a2678b12-1ce0-44dc-bd77-699559b0a6b5	1.000
7d61921c-9b79-4e80-b200-e1952c6d0a7f	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	0.200
fc1ca9da-879c-4e24-bcaf-6beeaa353d52	82d6c32c-5066-4bb5-b27b-9460f4cd7485	21.000
fc1ca9da-879c-4e24-bcaf-6beeaa353d52	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	0.200
ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	b5a686e1-c9d6-4dc2-990e-9004184dce6e	2.000
ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	51bcfd37-35db-4111-b763-c990af473ed5	1.000
ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	1.000
ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	287ac188-ab62-4133-8cb8-1fe5c2ba81c6	20.000
ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	eb7c4cf1-14aa-4919-abe9-0fcccfd58087	80.000
ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	0309a102-05ed-42ac-9f96-54133747bd12	1.000
ec345cf4-fbe5-4f58-b69c-00b5a2a9692d	8a2f7b63-e1a7-40c3-8a97-ba003a78f7c5	30.000
fc1ca9da-879c-4e24-bcaf-6beeaa353d52	a2678b12-1ce0-44dc-bd77-699559b0a6b5	1.000
fc1ca9da-879c-4e24-bcaf-6beeaa353d52	287ac188-ab62-4133-8cb8-1fe5c2ba81c6	20.000
fc1ca9da-879c-4e24-bcaf-6beeaa353d52	c64db342-b7e6-456d-a071-0da2d8d19687	10.000
fc1ca9da-879c-4e24-bcaf-6beeaa353d52	b6e1a29f-a042-4426-bfe0-1535bdbc32c3	10.000
fc1ca9da-879c-4e24-bcaf-6beeaa353d52	4f422f2d-bacd-49d7-8ea7-5342aed67783	1.000
7d61921c-9b79-4e80-b200-e1952c6d0a7f	b50fe91a-2532-4f2d-b32c-7dd6f44e1369	21.000
7d61921c-9b79-4e80-b200-e1952c6d0a7f	287ac188-ab62-4133-8cb8-1fe5c2ba81c6	20.000
7d61921c-9b79-4e80-b200-e1952c6d0a7f	c64db342-b7e6-456d-a071-0da2d8d19687	10.000
7d61921c-9b79-4e80-b200-e1952c6d0a7f	b6e1a29f-a042-4426-bfe0-1535bdbc32c3	10.000
7d61921c-9b79-4e80-b200-e1952c6d0a7f	4f422f2d-bacd-49d7-8ea7-5342aed67783	1.000
a55c1d5a-b00e-42fd-8789-2c7f1846db5e	ae548a63-9f92-49f3-835d-416ff63e3454	9.000
a55c1d5a-b00e-42fd-8789-2c7f1846db5e	b4e212cb-1bb5-4d77-8bed-f0aa40369313	20.000
a55c1d5a-b00e-42fd-8789-2c7f1846db5e	a2678b12-1ce0-44dc-bd77-699559b0a6b5	1.000
a55c1d5a-b00e-42fd-8789-2c7f1846db5e	4f422f2d-bacd-49d7-8ea7-5342aed67783	1.000
a55c1d5a-b00e-42fd-8789-2c7f1846db5e	80212a72-af92-4cd5-92bd-09165f651f94	1.000
c7a2d38d-6501-41e6-a1ed-23da96964462	35a64e9b-02f9-4038-8f07-13f20cff2451	8.000
c7a2d38d-6501-41e6-a1ed-23da96964462	189f4e09-11b2-4b66-a1e7-8e21922f04e9	1.000
c7a2d38d-6501-41e6-a1ed-23da96964462	ccfd91fb-ca81-440d-bf5b-00c92149cdb6	100.000
c7a2d38d-6501-41e6-a1ed-23da96964462	b4e212cb-1bb5-4d77-8bed-f0aa40369313	250.000
c7a2d38d-6501-41e6-a1ed-23da96964462	5a6c9051-cd58-4212-977e-72e9a45df542	150.000
c7a2d38d-6501-41e6-a1ed-23da96964462	4b2282dd-7af3-435f-90c9-26581b9cf2e7	1.000
c7a2d38d-6501-41e6-a1ed-23da96964462	80212a72-af92-4cd5-92bd-09165f651f94	1.000
c415e7c5-f88c-4134-a009-1572b475597a	35a64e9b-02f9-4038-8f07-13f20cff2451	8.000
c415e7c5-f88c-4134-a009-1572b475597a	4b2282dd-7af3-435f-90c9-26581b9cf2e7	1.000
c415e7c5-f88c-4134-a009-1572b475597a	ccfd91fb-ca81-440d-bf5b-00c92149cdb6	100.000
c415e7c5-f88c-4134-a009-1572b475597a	ae548a63-9f92-49f3-835d-416ff63e3454	150.000
c415e7c5-f88c-4134-a009-1572b475597a	189f4e09-11b2-4b66-a1e7-8e21922f04e9	1.000
c415e7c5-f88c-4134-a009-1572b475597a	b4e212cb-1bb5-4d77-8bed-f0aa40369313	250.000
c415e7c5-f88c-4134-a009-1572b475597a	c64db342-b7e6-456d-a071-0da2d8d19687	50.000
c415e7c5-f88c-4134-a009-1572b475597a	24a2471c-dbfa-4592-bcd4-5a8c02fa40b8	2.000
c415e7c5-f88c-4134-a009-1572b475597a	80212a72-af92-4cd5-92bd-09165f651f94	1.000
43917f96-b967-4c4f-9678-1958394f3757	51bcfd37-35db-4111-b763-c990af473ed5	1.000
43917f96-b967-4c4f-9678-1958394f3757	b5a686e1-c9d6-4dc2-990e-9004184dce6e	1.000
43917f96-b967-4c4f-9678-1958394f3757	0309a102-05ed-42ac-9f96-54133747bd12	1.000
43917f96-b967-4c4f-9678-1958394f3757	d03ff8e1-212d-4bd7-be3d-abbe3daaf9b5	40.000
43917f96-b967-4c4f-9678-1958394f3757	3c142107-8b41-4e33-9b30-380e2073b9b5	50.000
43917f96-b967-4c4f-9678-1958394f3757	ea07a1e3-dd66-4c2f-b9f1-945f7085d7ba	20.000
43917f96-b967-4c4f-9678-1958394f3757	8c9017b1-93b4-4696-b334-d2dc5ac9ede3	1.000
43917f96-b967-4c4f-9678-1958394f3757	74b00c93-0505-4c7a-8207-55aee5f9baf5	1.000
\.


--
-- Data for Name: settings; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.settings (key, value, updated_at, updated_by) FROM stdin;
daily_goal	0	2026-11-26 21:34:09.415059-03	\N
\.


--
-- Data for Name: shift_verifications; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.shift_verifications (shift_id, method, at, by_user) FROM stdin;
e81f3cac-e58c-4d35-b792-e1ab0ef7b058	transferencia	2026-12-05 01:21:02.647342-03	3e48deac-9672-4089-8718-47eedb8b61fb
92a8f314-6d48-4fba-858a-3d2cee80fe37	transferencia	2026-12-06 01:25:34.709264-03	3e48deac-9672-4089-8718-47eedb8b61fb
418658c4-1fc0-43d8-9147-9659ce4091ac	transferencia	2026-12-07 01:14:47.957716-03	3e48deac-9672-4089-8718-47eedb8b61fb
2a895bed-ed09-4f04-85c1-270ed19a7fc3	transferencia	2026-12-08 01:39:11.292648-03	3e48deac-9672-4089-8718-47eedb8b61fb
9914558b-e169-403c-a286-d5126e8f02bd	transferencia	2026-12-09 01:12:09.607211-03	3e48deac-9672-4089-8718-47eedb8b61fb
2372f475-cb01-420a-8e6e-2b00146f280a	transferencia	2026-12-09 23:10:49.947175-03	3e48deac-9672-4089-8718-47eedb8b61fb
43a2d75c-06ac-49d5-b4c4-e89bd306c948	transferencia	2026-12-10 23:19:55.900587-03	3e48deac-9672-4089-8718-47eedb8b61fb
135ee06b-f817-493c-993f-cbaa5bcbfe4c	qr	2026-12-11 00:58:09.874178-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
135ee06b-f817-493c-993f-cbaa5bcbfe4c	transferencia	2026-12-11 00:58:09.874178-03	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c
b4f3db2a-fdc1-4083-af19-c4096c8bff83	transferencia	2026-12-12 00:45:50.549087-03	3e48deac-9672-4089-8718-47eedb8b61fb
5f7fd083-0ac2-4966-8da4-9a96319c3db2	transferencia	2026-12-13 00:51:04.226628-03	3e48deac-9672-4089-8718-47eedb8b61fb
54833be7-59e6-4354-a95d-e792a109818d	transferencia	2026-12-14 00:11:24.34521-03	3e48deac-9672-4089-8718-47eedb8b61fb
c543d24c-fdf8-4a11-b2b4-d77da18d5425	transferencia	2026-12-16 00:51:27.295403-03	3e3a3756-f5f3-4d77-8405-025f194cc5f9
11de3ad5-3ba2-47a7-a644-4288cdc5b53f	transferencia	2026-12-16 23:54:03.716082-03	3e48deac-9672-4089-8718-47eedb8b61fb
23c5e451-4292-45e7-b8f1-9f7c20d78d20	transferencia	2026-12-18 00:13:21.047151-03	3e48deac-9672-4089-8718-47eedb8b61fb
c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	transferencia	2026-12-19 00:06:22.423366-03	3e48deac-9672-4089-8718-47eedb8b61fb
f06309fb-cb7b-4f12-aac3-ed8f231922fa	transferencia	2026-12-20 00:34:51.81678-03	3e48deac-9672-4089-8718-47eedb8b61fb
d4af1832-2bd9-4333-9283-33182c309b11	transferencia	2026-12-21 00:57:12.534955-03	3e48deac-9672-4089-8718-47eedb8b61fb
aef1942e-dc47-437d-84bf-bed06e2ea6bd	transferencia	2026-12-23 00:14:05.075819-03	3e48deac-9672-4089-8718-47eedb8b61fb
70c1f44f-0e52-4a69-9972-d914a15f28d2	transferencia	2026-12-24 00:00:35.300378-03	3e48deac-9672-4089-8718-47eedb8b61fb
fc80103b-0d06-41b5-a645-e54cda633b0d	transferencia	2026-12-26 01:20:35.113688-03	3e48deac-9672-4089-8718-47eedb8b61fb
45952646-b53c-4281-97df-de7973ff19b0	transferencia	2026-12-27 00:38:36.73713-03	3e48deac-9672-4089-8718-47eedb8b61fb
32f058bd-795a-48fa-ab68-44f7947ac48e	transferencia	2026-12-28 00:34:17.707042-03	3e48deac-9672-4089-8718-47eedb8b61fb
3a3d5bb3-2e79-493d-99d9-5cedfe34b104	transferencia	2026-12-30 00:13:34.720446-03	3e48deac-9672-4089-8718-47eedb8b61fb
ba07d015-6ef9-4206-9236-2d0fb834742b	transferencia	2026-12-30 23:59:46.659489-03	3e48deac-9672-4089-8718-47eedb8b61fb
\.


--
-- Data for Name: shifts; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.shifts (id, business_day, opened_by, opened_at, opening_cash, closed_by, closed_at, counted_cash, expected_cash, diff, diff_status, close_note) FROM stdin;
457b8ddb-252c-4cfa-9844-f2d1bbd00cc6	2026-11-26	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 22:04:17.048318-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 22:04:26.76163-03	0	0	0	exacto	\N
f566a69d-adcf-4e29-b35b-8793fc15ff79	2026-11-26	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 22:05:29.956808-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 22:05:37.110323-03	0	0	0	exacto	\N
e81f3cac-e58c-4d35-b792-e1ab0ef7b058	2026-12-03	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-03 20:55:20.938791-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-05 01:21:02.647342-03	162900	154000	8900	fuera	La caja empezo con mas dinero de lo esperado
ec39ea1d-1e18-460c-9e3b-02929aa6e2cc	2026-12-05	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-05 04:13:49.603198-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-05 04:39:11.934663-03	10000	10000	0	exacto	\N
8cae306e-979b-4278-bc79-1d282ecd67f3	2026-12-05	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-05 04:45:36.481307-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-05 04:57:18.642797-03	15000	15000	0	exacto	\N
92a8f314-6d48-4fba-858a-3d2cee80fe37	2026-12-05	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-05 19:53:04.284394-03	122400	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-06 01:25:34.709264-03	177900	177892	8	tolerancia	\N
418658c4-1fc0-43d8-9147-9659ce4091ac	2026-12-06	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-06 19:49:17.625895-03	25800	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-07 01:14:47.957716-03	112900	43800	69100	fuera	Las opciones no se configuraron bien al iniciar el turno
2a895bed-ed09-4f04-85c1-270ed19a7fc3	2026-12-07	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-07 19:24:10.849824-03	10200	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-08 01:39:11.292648-03	92700	92700	0	exacto	\N
9914558b-e169-403c-a286-d5126e8f02bd	2026-12-08	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-08 19:11:10.057105-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-09 01:12:09.607211-03	28500	28500	0	exacto	\N
2372f475-cb01-420a-8e6e-2b00146f280a	2026-12-09	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-09 19:48:51.446875-03	62400	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-09 23:10:49.947175-03	90700	89400	1300	fuera	Se gasto 700 de la caja para pagar pure de tomate
de9c5029-bdc7-4871-9fb8-b4576968947c	2026-12-09	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	2026-12-09 23:13:13.689251-03	95700	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	2026-12-10 00:56:40.689338-03	88700	95700	-7000	fuera	Los 2 le erramos el calculo con el erick, esta fue la plata con la que arranco la caja
43a2d75c-06ac-49d5-b4c4-e89bd306c948	2026-12-10	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-10 20:06:02.003105-03	126700	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-10 23:19:55.900587-03	156700	156700	0	exacto	\N
1f84021b-df48-4c76-b634-966983d14209	2026-12-10	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	2026-12-10 01:22:28.31197-03	88700	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	2026-12-10 01:23:00-03	122700	122700	0	exacto	\N
d15b12cb-c63e-4281-82ae-004938d799ab	2026-12-10	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	2026-12-10 02:07:39.301904-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-10 04:08:00-03	0	0	0	exacto	\N
135ee06b-f817-493c-993f-cbaa5bcbfe4c	2026-12-10	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	2026-12-10 23:23:16.362311-03	144700	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	2026-12-11 00:58:09.874178-03	133700	133700	0	exacto	\N
b4f3db2a-fdc1-4083-af19-c4096c8bff83	2026-12-11	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-11 19:56:50.552912-03	133700	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-12 00:45:50.549087-03	133200	133200	0	exacto	\N
5f7fd083-0ac2-4966-8da4-9a96319c3db2	2026-12-12	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-12 19:52:39.983987-03	132200	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-13 00:51:04.226628-03	134300	134800	-500	tolerancia	\N
54833be7-59e6-4354-a95d-e792a109818d	2026-12-13	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-13 18:19:24.459398-03	146300	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-14 00:11:24.34521-03	162200	162200	0	exacto	\N
0eef58a6-7753-4966-a4ed-83ba969a11ce	2026-12-14	3e3a3756-f5f3-4d77-8405-025f194cc5f9	2026-12-14 20:08:05.91377-03	162200	3e3a3756-f5f3-4d77-8405-025f194cc5f9	2026-12-14 22:51:42.671781-03	191200	191200	0	exacto	\N
cffe9164-cbd0-4d06-89b3-e55e5bcc6d50	2026-12-15	3e3a3756-f5f3-4d77-8405-025f194cc5f9	2026-12-15 20:00:27.744821-03	0	3e3a3756-f5f3-4d77-8405-025f194cc5f9	2026-12-15 20:03:32.109091-03	0	0	0	exacto	\N
c543d24c-fdf8-4a11-b2b4-d77da18d5425	2026-12-15	3e3a3756-f5f3-4d77-8405-025f194cc5f9	2026-12-15 20:11:37.091672-03	191200	3e3a3756-f5f3-4d77-8405-025f194cc5f9	2026-12-16 00:51:27.295403-03	99200	99142	58	tolerancia	\N
11de3ad5-3ba2-47a7-a644-4288cdc5b53f	2026-12-16	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-16 20:00:54.528501-03	103200	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-16 23:54:03.716082-03	136700	136700	0	exacto	\N
23c5e451-4292-45e7-b8f1-9f7c20d78d20	2026-12-17	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-17 20:20:24.340457-03	144200	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-18 00:13:21.047151-03	131200	129698	1502	fuera	envio
c01ee68d-b20d-4d4f-ac81-f0af9aa7a0c4	2026-12-18	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-18 20:13:08.729632-03	131700	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-19 00:06:22.423366-03	58700	58700	0	exacto	\N
cf086bf7-4067-4f84-8cfa-164abba312a3	2026-12-19	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-19 00:35:28.366788-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-19 00:36:00.303952-03	9000	9000	0	exacto	\N
f06309fb-cb7b-4f12-aac3-ed8f231922fa	2026-12-19	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-19 20:07:13.944592-03	18100	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-20 00:34:51.81678-03	34100	34100	0	exacto	\N
d4af1832-2bd9-4333-9283-33182c309b11	2026-12-20	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-20 19:57:15.668582-03	30100	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-21 00:57:12.534955-03	99100	99096	4	tolerancia	\N
48f4e776-2bdb-418a-b32f-fce7c25e585e	2026-12-21	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	2026-12-21 18:06:51.950455-03	0	b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	2026-12-21 18:10:51.925201-03	0	0	0	exacto	\N
aef1942e-dc47-437d-84bf-bed06e2ea6bd	2026-12-22	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-22 19:42:00.728229-03	108100	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-23 00:14:05.075819-03	145100	145096	4	tolerancia	\N
70c1f44f-0e52-4a69-9972-d914a15f28d2	2026-12-23	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-23 20:06:21.878706-03	145100	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-24 00:00:35.300378-03	179700	179700	0	exacto	\N
fc80103b-0d06-41b5-a645-e54cda633b0d	2026-12-25	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-25 20:12:25.551458-03	181200	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-26 01:20:35.113688-03	200200	200200	0	exacto	\N
45952646-b53c-4281-97df-de7973ff19b0	2026-12-26	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-26 20:04:15.828091-03	40600	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-27 00:38:36.73713-03	51600	51600	0	exacto	\N
32f058bd-795a-48fa-ab68-44f7947ac48e	2026-12-27	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-27 20:00:06.613435-03	54600	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-28 00:34:17.707042-03	90000	89600	400	tolerancia	\N
3a3d5bb3-2e79-493d-99d9-5cedfe34b104	2026-12-29	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-29 20:01:29.621683-03	109600	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-30 00:13:34.720446-03	156700	156700	0	exacto	\N
ba07d015-6ef9-4206-9236-2d0fb834742b	2026-12-30	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-30 19:49:56.711375-03	62200	3e48deac-9672-4089-8718-47eedb8b61fb	2026-12-30 23:59:46.659489-03	101700	101700	0	exacto	\N
bd2d4f66-01e1-48e7-b6df-6e97edd21a57	2027-01-01	3e48deac-9672-4089-8718-47eedb8b61fb	2027-01-01 19:53:40.548259-03	41500	\N	\N	\N	\N	\N	\N	\N
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.users (id, name, username, role, password_hash, pin_hash, active, created_at) FROM stdin;
3e48deac-9672-4089-8718-47eedb8b61fb	Erick	erick	admin	$argon2id$v=19$m=19456,t=2,p=1$kjXvXWdVcHfQw93vEMXAvw$Luf7GJ5HMBUJVDWq0diVRAg//5Ghtm8TWOFUXUkkRK4	\N	t	2026-10-21 19:28:10.991241-03
b13e70dd-ebb7-473e-abf5-0b0fc8e2d43c	Grimm	grimm	admin	$argon2id$v=19$m=19456,t=2,p=1$4bF75TaAhRHoxSHirXOnAw$zzn30xcRM+hguVpTeDAAwLeZwbh9iG8Dar/1vcL/jvw	\N	t	2026-12-09 23:08:01.172736-03
dfd21166-4e71-4f61-9129-395e69f772d8	Fede	fede	cocina	\N	$argon2id$v=19$m=19456,t=2,p=1$UWfr+I7U793WtuB1kwsXzQ$+CZF7zSHuG/yq6rVQ4k0cW3avH20HQPAg7jPZJ0Nlfk	t	2026-10-21 19:28:12.173249-03
3e3a3756-f5f3-4d77-8405-025f194cc5f9	Euge	euge	admin	$argon2id$v=19$m=19456,t=2,p=1$3JjJsBV1z5FfFzDwJxUanQ$6FZi8GV4GitB1lMCLOSopTbrrwFUPUqjizO4q7x6V28	\N	t	2026-12-14 00:13:41.770498-03
\.


--
-- Name: audit_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: nakama
--

SELECT pg_catalog.setval('public.audit_log_id_seq', 977, true);


--
-- Name: order_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: nakama
--

SELECT pg_catalog.setval('public.order_events_id_seq', 720, true);


--
-- Name: order_lines_id_seq; Type: SEQUENCE SET; Schema: public; Owner: nakama
--

SELECT pg_catalog.setval('public.order_lines_id_seq', 270, true);


--
-- Name: achievements achievements_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.achievements
    ADD CONSTRAINT achievements_pkey PRIMARY KEY (shift_id, achievement_id);


--
-- Name: audit_log audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT audit_log_pkey PRIMARY KEY (id);


--
-- Name: cash_counts cash_counts_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.cash_counts
    ADD CONSTRAINT cash_counts_pkey PRIMARY KEY (shift_id, denomination);


--
-- Name: cash_moves cash_moves_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.cash_moves
    ADD CONSTRAINT cash_moves_pkey PRIMARY KEY (id);


--
-- Name: categories categories_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_pkey PRIMARY KEY (id);


--
-- Name: ingredients ingredients_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.ingredients
    ADD CONSTRAINT ingredients_pkey PRIMARY KEY (id);


--
-- Name: menu_items menu_items_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.menu_items
    ADD CONSTRAINT menu_items_pkey PRIMARY KEY (id);


--
-- Name: order_events order_events_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.order_events
    ADD CONSTRAINT order_events_pkey PRIMARY KEY (id);


--
-- Name: order_lines order_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.order_lines
    ADD CONSTRAINT order_lines_pkey PRIMARY KEY (id);


--
-- Name: orders orders_day_number_uniq; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_day_number_uniq UNIQUE (business_day, number);


--
-- Name: orders orders_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_pkey PRIMARY KEY (id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: promo_lines promo_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.promo_lines
    ADD CONSTRAINT promo_lines_pkey PRIMARY KEY (promo_id, menu_item_id);


--
-- Name: recipe_lines recipe_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.recipe_lines
    ADD CONSTRAINT recipe_lines_pkey PRIMARY KEY (menu_item_id, ingredient_id);


--
-- Name: settings settings_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.settings
    ADD CONSTRAINT settings_pkey PRIMARY KEY (key);


--
-- Name: shift_verifications shift_verifications_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.shift_verifications
    ADD CONSTRAINT shift_verifications_pkey PRIMARY KEY (shift_id, method);


--
-- Name: shifts shifts_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.shifts
    ADD CONSTRAINT shifts_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: users users_username_key; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_username_key UNIQUE (username);


--
-- Name: audit_log_at_idx; Type: INDEX; Schema: public; Owner: nakama
--

CREATE INDEX audit_log_at_idx ON public.audit_log USING btree (at DESC);


--
-- Name: audit_log_entity_idx; Type: INDEX; Schema: public; Owner: nakama
--

CREATE INDEX audit_log_entity_idx ON public.audit_log USING btree (entity, entity_id);


--
-- Name: cash_moves_shift_idx; Type: INDEX; Schema: public; Owner: nakama
--

CREATE INDEX cash_moves_shift_idx ON public.cash_moves USING btree (shift_id);


--
-- Name: categories_label_uniq; Type: INDEX; Schema: public; Owner: nakama
--

CREATE UNIQUE INDEX categories_label_uniq ON public.categories USING btree (lower(btrim(label))) WHERE (deleted_at IS NULL);


--
-- Name: menu_items_category_idx; Type: INDEX; Schema: public; Owner: nakama
--

CREATE INDEX menu_items_category_idx ON public.menu_items USING btree (category_id) WHERE (deleted_at IS NULL);


--
-- Name: order_lines_order_idx; Type: INDEX; Schema: public; Owner: nakama
--

CREATE INDEX order_lines_order_idx ON public.order_lines USING btree (order_id);


--
-- Name: orders_shift_idx; Type: INDEX; Schema: public; Owner: nakama
--

CREATE INDEX orders_shift_idx ON public.orders USING btree (shift_id);


--
-- Name: orders_status_idx; Type: INDEX; Schema: public; Owner: nakama
--

CREATE INDEX orders_status_idx ON public.orders USING btree (status) WHERE (status <> 'entregado'::public.order_status);


--
-- Name: payments_order_idx; Type: INDEX; Schema: public; Owner: nakama
--

CREATE INDEX payments_order_idx ON public.payments USING btree (order_id);


--
-- Name: shifts_day_idx; Type: INDEX; Schema: public; Owner: nakama
--

CREATE INDEX shifts_day_idx ON public.shifts USING btree (business_day DESC);


--
-- Name: shifts_one_open; Type: INDEX; Schema: public; Owner: nakama
--

CREATE UNIQUE INDEX shifts_one_open ON public.shifts USING btree (((closed_at IS NULL))) WHERE (closed_at IS NULL);


--
-- Name: achievements achievements_shift_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.achievements
    ADD CONSTRAINT achievements_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES public.shifts(id) ON DELETE CASCADE;


--
-- Name: audit_log audit_log_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT audit_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: cash_counts cash_counts_shift_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.cash_counts
    ADD CONSTRAINT cash_counts_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES public.shifts(id) ON DELETE CASCADE;


--
-- Name: cash_moves cash_moves_by_user_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.cash_moves
    ADD CONSTRAINT cash_moves_by_user_fkey FOREIGN KEY (by_user) REFERENCES public.users(id);


--
-- Name: cash_moves cash_moves_shift_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.cash_moves
    ADD CONSTRAINT cash_moves_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES public.shifts(id) ON DELETE CASCADE;


--
-- Name: menu_items menu_items_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.menu_items
    ADD CONSTRAINT menu_items_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.categories(id);


--
-- Name: order_events order_events_by_user_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.order_events
    ADD CONSTRAINT order_events_by_user_fkey FOREIGN KEY (by_user) REFERENCES public.users(id);


--
-- Name: order_events order_events_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.order_events
    ADD CONSTRAINT order_events_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: order_lines order_lines_menu_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.order_lines
    ADD CONSTRAINT order_lines_menu_item_id_fkey FOREIGN KEY (menu_item_id) REFERENCES public.menu_items(id);


--
-- Name: order_lines order_lines_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.order_lines
    ADD CONSTRAINT order_lines_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: orders orders_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: orders orders_shift_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES public.shifts(id);


--
-- Name: payments payments_by_user_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_by_user_fkey FOREIGN KEY (by_user) REFERENCES public.users(id);


--
-- Name: payments payments_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id);


--
-- Name: promo_lines promo_lines_menu_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.promo_lines
    ADD CONSTRAINT promo_lines_menu_item_id_fkey FOREIGN KEY (menu_item_id) REFERENCES public.menu_items(id);


--
-- Name: promo_lines promo_lines_promo_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.promo_lines
    ADD CONSTRAINT promo_lines_promo_id_fkey FOREIGN KEY (promo_id) REFERENCES public.menu_items(id) ON DELETE CASCADE;


--
-- Name: recipe_lines recipe_lines_ingredient_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.recipe_lines
    ADD CONSTRAINT recipe_lines_ingredient_id_fkey FOREIGN KEY (ingredient_id) REFERENCES public.ingredients(id);


--
-- Name: recipe_lines recipe_lines_menu_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.recipe_lines
    ADD CONSTRAINT recipe_lines_menu_item_id_fkey FOREIGN KEY (menu_item_id) REFERENCES public.menu_items(id) ON DELETE CASCADE;


--
-- Name: settings settings_updated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.settings
    ADD CONSTRAINT settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: shift_verifications shift_verifications_by_user_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.shift_verifications
    ADD CONSTRAINT shift_verifications_by_user_fkey FOREIGN KEY (by_user) REFERENCES public.users(id);


--
-- Name: shift_verifications shift_verifications_shift_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.shift_verifications
    ADD CONSTRAINT shift_verifications_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES public.shifts(id) ON DELETE CASCADE;


--
-- Name: shifts shifts_closed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.shifts
    ADD CONSTRAINT shifts_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES public.users(id);


--
-- Name: shifts shifts_opened_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.shifts
    ADD CONSTRAINT shifts_opened_by_fkey FOREIGN KEY (opened_by) REFERENCES public.users(id);


--
-- PostgreSQL database dump complete
--

\unrestrict nakama

