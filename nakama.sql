--
-- PostgreSQL database dump
--

\restrict fc3HexF1iu0695F0YurwpZSP0sng7KepvMfsmsbEbB1jqBN0REAJqsDGpnAC3Wd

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
    cancel_reason text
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
31	2026-10-21 20:14:26.511403-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	118ba8ee-92fa-45b8-b81a-e548ef211ba6	abrir	\N	{"businessDay": "2026-10-21", "openingCash": 0}	\N
64	2026-10-21 20:21:08.741926-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	118ba8ee-92fa-45b8-b81a-e548ef211ba6	cerrar	\N	{"diff": 0, "status": "none", "counted": 0, "expected": 0}	\N
97	2026-10-21 21:03:18.330565-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	0544349e-0fb4-4ad7-bb4d-c508cc91d066	abrir	\N	{"businessDay": "2026-10-21", "openingCash": 0}	\N
98	2026-10-21 21:03:27.954826-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	0544349e-0fb4-4ad7-bb4d-c508cc91d066	cerrar	\N	{"diff": 0, "status": "none", "counted": 0, "expected": 0}	\N
130	2026-10-23 19:28:03.734073-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	f2b07c07-dc4d-4d74-a687-f3e81dbf318c	abrir	\N	{"businessDay": "2026-10-23", "openingCash": 0}	\N
131	2026-10-23 19:30:07.084498-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	f2b07c07-dc4d-4d74-a687-f3e81dbf318c	cerrar	\N	{"diff": 0, "status": "none", "counted": 0, "expected": 0}	\N
132	2026-10-23 19:32:18.463312-03	3e48deac-9672-4089-8718-47eedb8b61fb	category	6155f897-3a17-4094-b861-bc1b6d4f3e97	crear	\N	{"id": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "icon": "flame", "sort": 3, "label": "Pizza"}	\N
133	2026-10-23 19:32:37.009874-03	3e48deac-9672-4089-8718-47eedb8b61fb	category	07a10911-d1e8-4490-8da7-736ac1d5385a	crear	\N	{"id": "07a10911-d1e8-4490-8da7-736ac1d5385a", "icon": "package", "sort": 4, "label": "Lomito"}	\N
134	2026-10-26 20:39:54.978242-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	af078a86-090f-43c0-bc96-03f65498bccc	abrir	\N	{"businessDay": "2026-10-26", "openingCash": 0}	\N
135	2026-10-26 20:49:16.938754-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	514f194d-e1cb-4040-bff7-626239e1bde9	crear	\N	{"id": "514f194d-e1cb-4040-bff7-626239e1bde9", "min": 2, "cost": 13000, "name": "jamon cocido", "unit": "kg", "stock": 1}	\N
136	2026-10-26 20:50:31.443847-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	fc488272-51db-48db-9c10-6db0ca0a3ef7	crear	\N	{"id": "fc488272-51db-48db-9c10-6db0ca0a3ef7", "min": 1, "cost": 7000, "name": "Morron Rojo", "unit": "kg", "stock": 1}	\N
137	2026-10-26 20:51:33.419162-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	6e3b019f-5f5c-4135-a018-a51e505ea4d3	crear	\N	{"id": "6e3b019f-5f5c-4135-a018-a51e505ea4d3", "min": 4, "cost": 12000, "name": "Muzarella", "unit": "kg", "stock": 4}	\N
138	2026-10-26 20:52:07.721671-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	66d61671-bada-4fbb-a492-a82d2e39d917	crear	\N	{"id": "66d61671-bada-4fbb-a492-a82d2e39d917", "min": 3, "cost": 1200, "name": "salsa de tomate", "unit": "l", "stock": 1}	\N
139	2026-10-26 20:52:40.426871-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	d0c92ffa-ce66-458c-8adc-2857a898ae1b	crear	\N	{"id": "d0c92ffa-ce66-458c-8adc-2857a898ae1b", "min": 1, "cost": 9000, "name": "Aceituna", "unit": "kg", "stock": 0.1}	\N
140	2026-10-26 20:53:46.176884-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	afe21b1b-6484-45ba-9e05-52c27d099d6d	crear	\N	{"id": "afe21b1b-6484-45ba-9e05-52c27d099d6d", "min": 1, "cost": 7000, "name": "Levadura", "unit": "kg", "stock": 1}	\N
141	2026-10-26 20:54:07.564916-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	4098113d-3605-4f1d-9102-fbd5f23a30d2	crear	\N	{"id": "4098113d-3605-4f1d-9102-fbd5f23a30d2", "min": 5, "cost": 1200, "name": "Harina 0000", "unit": "kg", "stock": 1}	\N
142	2026-10-26 20:54:57.038911-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	5a752f0c-eb5f-492d-bdae-14ad2961441a	crear	\N	{"id": "5a752f0c-eb5f-492d-bdae-14ad2961441a", "min": 1, "cost": 2600, "name": "Sal", "unit": "kg", "stock": 1}	\N
143	2026-10-26 20:55:18.602001-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	51bd23ab-7ec9-4230-bd62-509d87b94742	crear	\N	{"id": "51bd23ab-7ec9-4230-bd62-509d87b94742", "min": 1, "cost": 1600, "name": "Azucar", "unit": "kg", "stock": 1}	\N
144	2026-10-26 20:55:30.078832-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	97060c4b-c3da-4eb4-8b22-11df8bf0e925	crear	\N	{"id": "97060c4b-c3da-4eb4-8b22-11df8bf0e925", "min": 1, "cost": 3000, "name": "Aceite", "unit": "l", "stock": 1}	\N
145	2026-10-26 21:00:46.655386-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0a096170-b4e6-40cd-9172-39cdb5a1e8c9	crear	\N	{"name": "Mozzarella", "price": 12000, "stock": null, "active": true, "recipe": [["97060c4b-c3da-4eb4-8b22-11df8bf0e925", 2.5], ["4098113d-3605-4f1d-9102-fbd5f23a30d2", 200], ["6e3b019f-5f5c-4135-a018-a51e505ea4d3", 250], ["66d61671-bada-4fbb-a492-a82d2e39d917", 100], ["afe21b1b-6484-45ba-9e05-52c27d099d6d", 4], ["d0c92ffa-ce66-458c-8adc-2857a898ae1b", 20]], "prepMin": 10, "categoryId": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	\N
146	2026-10-26 21:02:31.028084-03	3e48deac-9672-4089-8718-47eedb8b61fb	ingredient	0bb48bbb-8250-4a10-9764-4ab4ec23ef5a	crear	\N	{"id": "0bb48bbb-8250-4a10-9764-4ab4ec23ef5a", "min": 10, "cost": 360, "name": "Prepizza", "unit": "u", "stock": 10}	\N
147	2026-10-26 21:03:08.317667-03	3e48deac-9672-4089-8718-47eedb8b61fb	menu_item	0a096170-b4e6-40cd-9172-39cdb5a1e8c9	editar	{"id": "0a096170-b4e6-40cd-9172-39cdb5a1e8c9", "name": "Mozzarella", "price": 12000, "stock": null, "active": true, "prep_min": 10, "category_id": "6155f897-3a17-4094-b861-bc1b6d4f3e97"}	{"cat": "6155f897-3a17-4094-b861-bc1b6d4f3e97", "name": "Mozzarella", "price": 12000, "stock": null, "active": true, "prepMin": 10}	\N
148	2026-10-26 21:07:17.085519-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	018014ad-d629-42e1-8029-a4fd35ed3ed9	crear	\N	{"total": 13000, "number": 1, "payStatus": "pagado"}	\N
149	2026-10-26 21:09:09.719437-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	c26290b5-dccb-4265-949f-30e2d8f49465	crear	\N	{"total": 12000, "number": 2, "payStatus": "pagado"}	\N
150	2026-11-26 19:27:02.291815-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	deedd573-5f29-4e09-98d5-ba0a5355d00c	crear	\N	{"total": 1000, "number": 3, "payStatus": "pagado"}	\N
151	2026-11-26 19:30:56.627387-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	40423080-8d22-4e23-a302-bc2b3a32385e	crear	\N	{"total": 2000, "number": 4, "payStatus": "pagado"}	\N
152	2026-11-26 20:37:43.848886-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	5ea2fa91-6bc9-4f7f-a5ae-37c195618227	crear	\N	{"total": 6200, "number": 5, "payStatus": "pagado"}	\N
153	2026-11-26 20:41:50.18144-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	5ea2fa91-6bc9-4f7f-a5ae-37c195618227	cancelar	{"total": 6200, "number": 5, "status": "nuevo", "payStatus": "pagado"}	{"status": "cancelado", "refunded": 6200, "stockReturned": true}	No había stock
154	2026-11-26 20:54:56.262846-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ebee2ae0-611a-4128-9fc7-4b7bc5a335b9	crear	\N	{"total": 1000, "number": 6, "payStatus": "pagado"}	\N
155	2026-11-26 20:55:03.328047-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	ebee2ae0-611a-4128-9fc7-4b7bc5a335b9	cancelar	{"total": 1000, "number": 6, "status": "nuevo", "payStatus": "pagado"}	{"status": "cancelado", "refunded": 1000, "stockReturned": true}	El cliente se fue
156	2026-11-26 20:55:16.732149-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	af078a86-090f-43c0-bc96-03f65498bccc	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 28000, "expected": 28000}	\N
157	2026-11-26 20:55:49.478309-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	a7bc8e0b-3651-43b5-857e-fa079aa46cfc	abrir	\N	{"businessDay": "2026-11-26", "openingCash": 0}	\N
158	2026-11-26 20:56:18.06793-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	772f79b6-73c1-45bd-835b-a25458805732	crear	\N	{"total": 12400, "number": 1, "payStatus": "pagado"}	\N
159	2026-11-26 20:56:22.773594-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	272faa34-8aac-4b7d-9f65-23c97f6070c0	crear	\N	{"total": 1000, "number": 2, "payStatus": "pagado"}	\N
160	2026-11-26 20:56:30.499537-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	772f79b6-73c1-45bd-835b-a25458805732	cancelar	{"total": 12400, "number": 1, "status": "nuevo", "payStatus": "pagado"}	{"status": "cancelado", "refunded": 12400, "stockReturned": true}	Tardó demasiado
161	2026-11-26 20:57:02.873337-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	f08fa3f7-e609-4c83-bbcb-3bf0cea7d0cc	crear	\N	{"total": 1000, "number": 3, "payStatus": "pagado"}	\N
162	2026-11-26 20:57:33.576186-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	a7bc8e0b-3651-43b5-857e-fa079aa46cfc	cerrar	\N	{"diff": 0, "status": "exacto", "counted": 2000, "expected": 2000}	\N
163	2026-11-26 20:58:47.295422-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	f32ec382-4e61-46df-8d08-4a61d7252361	abrir	\N	{"businessDay": "2026-11-26", "openingCash": 0}	\N
164	2026-11-26 20:58:50.921931-03	3e48deac-9672-4089-8718-47eedb8b61fb	order	5d012cb1-f9b8-4213-9d54-ceaeaa6df368	crear	\N	{"total": 12400, "number": 4, "payStatus": "pagado"}	\N
165	2026-11-26 20:59:10.722471-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	f32ec382-4e61-46df-8d08-4a61d7252361	cerrar	\N	{"diff": -400, "status": "tolerancia", "counted": 12000, "expected": 12400}	\N
166	2026-11-26 21:10:08.156153-03	3e48deac-9672-4089-8718-47eedb8b61fb	shift	a6cc7c05-b332-41ef-9150-281d9533195f	abrir	\N	{"businessDay": "2026-11-26", "openingCash": 0}	\N
\.


--
-- Data for Name: cash_counts; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.cash_counts (shift_id, denomination, qty) FROM stdin;
af078a86-090f-43c0-bc96-03f65498bccc	20000	1
af078a86-090f-43c0-bc96-03f65498bccc	2000	4
a7bc8e0b-3651-43b5-857e-fa079aa46cfc	2000	1
f32ec382-4e61-46df-8d08-4a61d7252361	10000	1
f32ec382-4e61-46df-8d08-4a61d7252361	2000	1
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
\.


--
-- Data for Name: ingredients; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.ingredients (id, name, unit, stock, min, cost, deleted_at) FROM stdin;
22222222-2222-4222-8222-00000000000c	Agua (botella)	u	0.000	12.000	0	\N
22222222-2222-4222-8222-000000000002	Carne	kg	0.000	4.000	0	\N
22222222-2222-4222-8222-000000000006	Cebolla	kg	0.000	1.000	0	\N
22222222-2222-4222-8222-00000000000b	Gaseosa (lata)	u	0.000	24.000	0	\N
22222222-2222-4222-8222-000000000008	Huevo	u	0.000	12.000	0	\N
22222222-2222-4222-8222-000000000004	Lechuga	kg	0.000	1.000	0	\N
22222222-2222-4222-8222-000000000001	Pan	u	0.000	40.000	0	\N
22222222-2222-4222-8222-000000000007	Panceta	kg	0.000	1.000	0	\N
22222222-2222-4222-8222-00000000000a	Papa	kg	0.000	8.000	0	\N
22222222-2222-4222-8222-000000000003	Queso	kg	0.000	1.000	0	\N
22222222-2222-4222-8222-000000000009	Salsa BBQ	kg	0.000	0.500	0	\N
22222222-2222-4222-8222-000000000005	Tomate	kg	0.000	2.000	0	\N
514f194d-e1cb-4040-bff7-626239e1bde9	jamon cocido	kg	1.000	2.000	13000	\N
fc488272-51db-48db-9c10-6db0ca0a3ef7	Morron Rojo	kg	1.000	1.000	7000	\N
6e3b019f-5f5c-4135-a018-a51e505ea4d3	Muzarella	kg	4.000	4.000	12000	\N
66d61671-bada-4fbb-a492-a82d2e39d917	salsa de tomate	l	1.000	3.000	1200	\N
d0c92ffa-ce66-458c-8adc-2857a898ae1b	Aceituna	kg	0.100	1.000	9000	\N
afe21b1b-6484-45ba-9e05-52c27d099d6d	Levadura	kg	1.000	1.000	7000	\N
4098113d-3605-4f1d-9102-fbd5f23a30d2	Harina 0000	kg	1.000	5.000	1200	\N
5a752f0c-eb5f-492d-bdae-14ad2961441a	Sal	kg	1.000	1.000	2600	\N
51bd23ab-7ec9-4230-bd62-509d87b94742	Azucar	kg	1.000	1.000	1600	\N
97060c4b-c3da-4eb4-8b22-11df8bf0e925	Aceite	l	1.000	1.000	3000	\N
0bb48bbb-8250-4a10-9764-4ab4ec23ef5a	Prepizza	u	10.000	10.000	360	\N
\.


--
-- Data for Name: menu_items; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.menu_items (id, category_id, name, price, prep_min, stock, active, sort, deleted_at) FROM stdin;
33333333-3333-4333-8333-000000000002	11111111-1111-4111-8111-000000000001	Doble Carne	6200	14	\N	t	1	\N
33333333-3333-4333-8333-000000000003	11111111-1111-4111-8111-000000000001	Bacon	5800	12	2	t	2	\N
33333333-3333-4333-8333-000000000004	11111111-1111-4111-8111-000000000001	Vegetariana	4200	12	\N	t	3	\N
33333333-3333-4333-8333-000000000005	11111111-1111-4111-8111-000000000001	BBQ	5900	12	\N	t	4	\N
33333333-3333-4333-8333-000000000006	11111111-1111-4111-8111-000000000001	Especial de la Casa	6800	12	0	t	5	\N
33333333-3333-4333-8333-000000000007	11111111-1111-4111-8111-000000000002	Papas Fritas	2200	8	\N	t	0	\N
33333333-3333-4333-8333-000000000008	11111111-1111-4111-8111-000000000002	Aros de Cebolla	2400	8	\N	t	1	\N
33333333-3333-4333-8333-000000000009	11111111-1111-4111-8111-000000000003	Gaseosa	1500	2	\N	t	0	\N
33333333-3333-4333-8333-00000000000a	11111111-1111-4111-8111-000000000003	Agua	1200	2	\N	t	1	\N
0a096170-b4e6-40cd-9172-39cdb5a1e8c9	6155f897-3a17-4094-b861-bc1b6d4f3e97	Mozzarella	12000	10	\N	t	0	\N
33333333-3333-4333-8333-000000000001	11111111-1111-4111-8111-000000000001	Clásica	1000	12	44	t	0	\N
\.


--
-- Data for Name: order_events; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.order_events (id, order_id, from_status, to_status, at, by_user) FROM stdin;
2	018014ad-d629-42e1-8029-a4fd35ed3ed9	\N	nuevo	2026-10-26 21:07:17.085519-03	3e48deac-9672-4089-8718-47eedb8b61fb
3	c26290b5-dccb-4265-949f-30e2d8f49465	\N	nuevo	2026-10-26 21:09:09.719437-03	3e48deac-9672-4089-8718-47eedb8b61fb
4	deedd573-5f29-4e09-98d5-ba0a5355d00c	\N	nuevo	2026-11-26 19:27:02.291815-03	3e48deac-9672-4089-8718-47eedb8b61fb
5	018014ad-d629-42e1-8029-a4fd35ed3ed9	nuevo	preparando	2026-11-26 19:30:25.23971-03	dfd21166-4e71-4f61-9129-395e69f772d8
6	c26290b5-dccb-4265-949f-30e2d8f49465	nuevo	preparando	2026-11-26 19:30:26.363016-03	dfd21166-4e71-4f61-9129-395e69f772d8
7	018014ad-d629-42e1-8029-a4fd35ed3ed9	preparando	listo	2026-11-26 19:30:31.127918-03	dfd21166-4e71-4f61-9129-395e69f772d8
8	c26290b5-dccb-4265-949f-30e2d8f49465	preparando	listo	2026-11-26 19:30:32.01803-03	dfd21166-4e71-4f61-9129-395e69f772d8
9	018014ad-d629-42e1-8029-a4fd35ed3ed9	listo	entregado	2026-11-26 19:30:41.296879-03	3e48deac-9672-4089-8718-47eedb8b61fb
10	c26290b5-dccb-4265-949f-30e2d8f49465	listo	entregado	2026-11-26 19:30:44.334748-03	3e48deac-9672-4089-8718-47eedb8b61fb
11	deedd573-5f29-4e09-98d5-ba0a5355d00c	nuevo	preparando	2026-11-26 19:30:45.918415-03	dfd21166-4e71-4f61-9129-395e69f772d8
12	deedd573-5f29-4e09-98d5-ba0a5355d00c	preparando	listo	2026-11-26 19:30:46.768839-03	dfd21166-4e71-4f61-9129-395e69f772d8
13	deedd573-5f29-4e09-98d5-ba0a5355d00c	listo	entregado	2026-11-26 19:30:48.017641-03	3e48deac-9672-4089-8718-47eedb8b61fb
14	40423080-8d22-4e23-a302-bc2b3a32385e	\N	nuevo	2026-11-26 19:30:56.627387-03	3e48deac-9672-4089-8718-47eedb8b61fb
15	40423080-8d22-4e23-a302-bc2b3a32385e	nuevo	preparando	2026-11-26 19:31:02.382319-03	dfd21166-4e71-4f61-9129-395e69f772d8
16	40423080-8d22-4e23-a302-bc2b3a32385e	preparando	listo	2026-11-26 19:31:08.10644-03	dfd21166-4e71-4f61-9129-395e69f772d8
17	40423080-8d22-4e23-a302-bc2b3a32385e	listo	entregado	2026-11-26 19:51:04.444014-03	3e48deac-9672-4089-8718-47eedb8b61fb
18	5ea2fa91-6bc9-4f7f-a5ae-37c195618227	\N	nuevo	2026-11-26 20:37:43.848886-03	3e48deac-9672-4089-8718-47eedb8b61fb
19	5ea2fa91-6bc9-4f7f-a5ae-37c195618227	nuevo	cancelado	2026-11-26 20:41:50.18144-03	3e48deac-9672-4089-8718-47eedb8b61fb
20	ebee2ae0-611a-4128-9fc7-4b7bc5a335b9	\N	nuevo	2026-11-26 20:54:56.262846-03	3e48deac-9672-4089-8718-47eedb8b61fb
21	ebee2ae0-611a-4128-9fc7-4b7bc5a335b9	nuevo	cancelado	2026-11-26 20:55:03.328047-03	3e48deac-9672-4089-8718-47eedb8b61fb
22	772f79b6-73c1-45bd-835b-a25458805732	\N	nuevo	2026-11-26 20:56:18.06793-03	3e48deac-9672-4089-8718-47eedb8b61fb
23	272faa34-8aac-4b7d-9f65-23c97f6070c0	\N	nuevo	2026-11-26 20:56:22.773594-03	3e48deac-9672-4089-8718-47eedb8b61fb
24	772f79b6-73c1-45bd-835b-a25458805732	nuevo	cancelado	2026-11-26 20:56:30.499537-03	3e48deac-9672-4089-8718-47eedb8b61fb
25	f08fa3f7-e609-4c83-bbcb-3bf0cea7d0cc	\N	nuevo	2026-11-26 20:57:02.873337-03	3e48deac-9672-4089-8718-47eedb8b61fb
26	272faa34-8aac-4b7d-9f65-23c97f6070c0	nuevo	preparando	2026-11-26 20:57:19.984961-03	dfd21166-4e71-4f61-9129-395e69f772d8
27	f08fa3f7-e609-4c83-bbcb-3bf0cea7d0cc	nuevo	preparando	2026-11-26 20:57:20.437805-03	dfd21166-4e71-4f61-9129-395e69f772d8
28	272faa34-8aac-4b7d-9f65-23c97f6070c0	preparando	listo	2026-11-26 20:57:20.923741-03	dfd21166-4e71-4f61-9129-395e69f772d8
29	f08fa3f7-e609-4c83-bbcb-3bf0cea7d0cc	preparando	listo	2026-11-26 20:57:21.358741-03	dfd21166-4e71-4f61-9129-395e69f772d8
30	272faa34-8aac-4b7d-9f65-23c97f6070c0	listo	entregado	2026-11-26 20:57:27.204477-03	3e48deac-9672-4089-8718-47eedb8b61fb
31	f08fa3f7-e609-4c83-bbcb-3bf0cea7d0cc	listo	entregado	2026-11-26 20:57:28.479361-03	3e48deac-9672-4089-8718-47eedb8b61fb
32	5d012cb1-f9b8-4213-9d54-ceaeaa6df368	\N	nuevo	2026-11-26 20:58:50.921931-03	3e48deac-9672-4089-8718-47eedb8b61fb
33	5d012cb1-f9b8-4213-9d54-ceaeaa6df368	nuevo	preparando	2026-11-26 20:58:59.544275-03	dfd21166-4e71-4f61-9129-395e69f772d8
34	5d012cb1-f9b8-4213-9d54-ceaeaa6df368	preparando	listo	2026-11-26 20:59:00.306428-03	dfd21166-4e71-4f61-9129-395e69f772d8
35	5d012cb1-f9b8-4213-9d54-ceaeaa6df368	listo	entregado	2026-11-26 20:59:03.625419-03	3e48deac-9672-4089-8718-47eedb8b61fb
\.


--
-- Data for Name: order_lines; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.order_lines (id, order_id, menu_item_id, name, qty, note, unit_price, unit_cost, prep_min) FROM stdin;
2	018014ad-d629-42e1-8029-a4fd35ed3ed9	33333333-3333-4333-8333-000000000001	Clásica	1		1000	0	12
3	018014ad-d629-42e1-8029-a4fd35ed3ed9	0a096170-b4e6-40cd-9172-39cdb5a1e8c9	Mozzarella	1		12000	3660	10
4	c26290b5-dccb-4265-949f-30e2d8f49465	0a096170-b4e6-40cd-9172-39cdb5a1e8c9	Mozzarella	1		12000	3660	10
5	deedd573-5f29-4e09-98d5-ba0a5355d00c	33333333-3333-4333-8333-000000000001	Clásica	1		1000	0	12
6	40423080-8d22-4e23-a302-bc2b3a32385e	33333333-3333-4333-8333-000000000001	Clásica	2		1000	0	12
7	5ea2fa91-6bc9-4f7f-a5ae-37c195618227	33333333-3333-4333-8333-000000000002	Doble Carne	1		6200	0	14
8	ebee2ae0-611a-4128-9fc7-4b7bc5a335b9	33333333-3333-4333-8333-000000000001	Clásica	1		1000	0	12
9	772f79b6-73c1-45bd-835b-a25458805732	33333333-3333-4333-8333-000000000002	Doble Carne	2		6200	0	14
10	272faa34-8aac-4b7d-9f65-23c97f6070c0	33333333-3333-4333-8333-000000000001	Clásica	1		1000	0	12
11	f08fa3f7-e609-4c83-bbcb-3bf0cea7d0cc	33333333-3333-4333-8333-000000000001	Clásica	1		1000	0	12
12	5d012cb1-f9b8-4213-9d54-ceaeaa6df368	33333333-3333-4333-8333-000000000002	Doble Carne	2		6200	0	14
\.


--
-- Data for Name: orders; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.orders (id, shift_id, business_day, number, created_at, created_by, status, pay_status, target_ms, started_at, ready_at, delivered_at, total, cost, cancelled_at, cancel_reason) FROM stdin;
018014ad-d629-42e1-8029-a4fd35ed3ed9	af078a86-090f-43c0-bc96-03f65498bccc	2026-10-26	1	2026-10-26 21:07:17.085519-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	720000	2026-11-26 19:30:25.230489-03	2026-11-26 19:30:31.122911-03	2026-11-26 19:30:41.28103-03	13000	3660	\N	\N
c26290b5-dccb-4265-949f-30e2d8f49465	af078a86-090f-43c0-bc96-03f65498bccc	2026-10-26	2	2026-10-26 21:09:09.719437-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	600000	2026-11-26 19:30:26.357011-03	2026-11-26 19:30:32.014848-03	2026-11-26 19:30:44.327818-03	12000	3660	\N	\N
deedd573-5f29-4e09-98d5-ba0a5355d00c	af078a86-090f-43c0-bc96-03f65498bccc	2026-10-26	3	2026-11-26 19:27:02.291815-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	720000	2026-11-26 19:30:45.912825-03	2026-11-26 19:30:46.763328-03	2026-11-26 19:30:48.009283-03	1000	0	\N	\N
40423080-8d22-4e23-a302-bc2b3a32385e	af078a86-090f-43c0-bc96-03f65498bccc	2026-10-26	4	2026-11-26 19:30:56.627387-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	720000	2026-11-26 19:31:02.372442-03	2026-11-26 19:31:08.094515-03	2026-11-26 19:51:04.41077-03	2000	0	\N	\N
5ea2fa91-6bc9-4f7f-a5ae-37c195618227	af078a86-090f-43c0-bc96-03f65498bccc	2026-10-26	5	2026-11-26 20:37:43.848886-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pagado	840000	\N	\N	\N	6200	0	2026-11-26 20:41:50.18144-03	No había stock
ebee2ae0-611a-4128-9fc7-4b7bc5a335b9	af078a86-090f-43c0-bc96-03f65498bccc	2026-10-26	6	2026-11-26 20:54:56.262846-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pagado	720000	\N	\N	\N	1000	0	2026-11-26 20:55:03.328047-03	El cliente se fue
772f79b6-73c1-45bd-835b-a25458805732	a7bc8e0b-3651-43b5-857e-fa079aa46cfc	2026-11-26	1	2026-11-26 20:56:18.06793-03	3e48deac-9672-4089-8718-47eedb8b61fb	cancelado	pagado	840000	\N	\N	\N	12400	0	2026-11-26 20:56:30.499537-03	Tardó demasiado
272faa34-8aac-4b7d-9f65-23c97f6070c0	a7bc8e0b-3651-43b5-857e-fa079aa46cfc	2026-11-26	2	2026-11-26 20:56:22.773594-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	720000	2026-11-26 20:57:19.965922-03	2026-11-26 20:57:20.913373-03	2026-11-26 20:57:27.197837-03	1000	0	\N	\N
f08fa3f7-e609-4c83-bbcb-3bf0cea7d0cc	a7bc8e0b-3651-43b5-857e-fa079aa46cfc	2026-11-26	3	2026-11-26 20:57:02.873337-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	720000	2026-11-26 20:57:20.413332-03	2026-11-26 20:57:21.348499-03	2026-11-26 20:57:28.471595-03	1000	0	\N	\N
5d012cb1-f9b8-4213-9d54-ceaeaa6df368	f32ec382-4e61-46df-8d08-4a61d7252361	2026-11-26	4	2026-11-26 20:58:50.921931-03	3e48deac-9672-4089-8718-47eedb8b61fb	entregado	pagado	840000	2026-11-26 20:58:59.514997-03	2026-11-26 20:59:00.297772-03	2026-11-26 20:59:03.612568-03	12400	0	\N	\N
\.


--
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.payments (id, order_id, method, amount, given, change, at, by_user) FROM stdin;
60c048f5-5420-4b23-80c9-c0df945ca6a4	018014ad-d629-42e1-8029-a4fd35ed3ed9	efectivo	13000	20000	7000	2026-10-26 21:07:17.085519-03	3e48deac-9672-4089-8718-47eedb8b61fb
86013119-4553-43f1-8075-a52fe2012d50	c26290b5-dccb-4265-949f-30e2d8f49465	efectivo	12000	12000	0	2026-10-26 21:09:09.719437-03	3e48deac-9672-4089-8718-47eedb8b61fb
a550f8ac-dcb6-4826-92cd-95c74350b42c	deedd573-5f29-4e09-98d5-ba0a5355d00c	efectivo	1000	1000	0	2026-11-26 19:27:02.291815-03	3e48deac-9672-4089-8718-47eedb8b61fb
2b98b281-9447-4cd0-985e-899f9e983202	40423080-8d22-4e23-a302-bc2b3a32385e	efectivo	2000	2000	0	2026-11-26 19:30:56.627387-03	3e48deac-9672-4089-8718-47eedb8b61fb
ec6b0f1d-6b4e-49c9-8c17-9dcffd4d7222	5ea2fa91-6bc9-4f7f-a5ae-37c195618227	efectivo	6200	6200	0	2026-11-26 20:37:43.848886-03	3e48deac-9672-4089-8718-47eedb8b61fb
519ac7a1-0ebf-40c4-972b-e15692726b9f	5ea2fa91-6bc9-4f7f-a5ae-37c195618227	efectivo	-6200	\N	\N	2026-11-26 20:41:50.18144-03	3e48deac-9672-4089-8718-47eedb8b61fb
4811141a-6374-45c7-bdf4-9e945d6786a6	ebee2ae0-611a-4128-9fc7-4b7bc5a335b9	efectivo	1000	1000	0	2026-11-26 20:54:56.262846-03	3e48deac-9672-4089-8718-47eedb8b61fb
ff4ea874-afd7-42d5-88d8-ab38f122b2af	ebee2ae0-611a-4128-9fc7-4b7bc5a335b9	efectivo	-1000	\N	\N	2026-11-26 20:55:03.328047-03	3e48deac-9672-4089-8718-47eedb8b61fb
d61838ba-5008-4163-a503-eb7de323ae83	772f79b6-73c1-45bd-835b-a25458805732	efectivo	12400	12400	0	2026-11-26 20:56:18.06793-03	3e48deac-9672-4089-8718-47eedb8b61fb
26513f39-da86-44b1-ba16-f6f8b070308b	272faa34-8aac-4b7d-9f65-23c97f6070c0	efectivo	1000	1000	0	2026-11-26 20:56:22.773594-03	3e48deac-9672-4089-8718-47eedb8b61fb
1656b32b-9e43-477e-a4d1-1bfa0bd4979b	772f79b6-73c1-45bd-835b-a25458805732	efectivo	-12400	\N	\N	2026-11-26 20:56:30.499537-03	3e48deac-9672-4089-8718-47eedb8b61fb
ea923426-6148-4ccd-9e4d-d2743623103a	f08fa3f7-e609-4c83-bbcb-3bf0cea7d0cc	efectivo	1000	1000	0	2026-11-26 20:57:02.873337-03	3e48deac-9672-4089-8718-47eedb8b61fb
07435ee3-432c-41c6-8e29-1058d2a4600c	5d012cb1-f9b8-4213-9d54-ceaeaa6df368	efectivo	12400	12400	0	2026-11-26 20:58:50.921931-03	3e48deac-9672-4089-8718-47eedb8b61fb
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
\.


--
-- Data for Name: shift_verifications; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.shift_verifications (shift_id, method, at, by_user) FROM stdin;
\.


--
-- Data for Name: shifts; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.shifts (id, business_day, opened_by, opened_at, opening_cash, closed_by, closed_at, counted_cash, expected_cash, diff, diff_status, close_note) FROM stdin;
118ba8ee-92fa-45b8-b81a-e548ef211ba6	2026-10-21	3e48deac-9672-4089-8718-47eedb8b61fb	2026-10-21 20:14:26.511403-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-10-21 20:21:08.741926-03	0	0	0	exacto	\N
0544349e-0fb4-4ad7-bb4d-c508cc91d066	2026-10-21	3e48deac-9672-4089-8718-47eedb8b61fb	2026-10-21 21:03:18.330565-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-10-21 21:03:27.954826-03	0	0	0	exacto	\N
f2b07c07-dc4d-4d74-a687-f3e81dbf318c	2026-10-23	3e48deac-9672-4089-8718-47eedb8b61fb	2026-10-23 19:28:03.734073-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-10-23 19:30:07.084498-03	0	0	0	exacto	\N
af078a86-090f-43c0-bc96-03f65498bccc	2026-10-26	3e48deac-9672-4089-8718-47eedb8b61fb	2026-10-26 20:39:54.978242-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 20:55:16.732149-03	28000	28000	0	exacto	\N
a7bc8e0b-3651-43b5-857e-fa079aa46cfc	2026-11-26	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 20:55:49.478309-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 20:57:33.576186-03	2000	2000	0	exacto	\N
f32ec382-4e61-46df-8d08-4a61d7252361	2026-11-26	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 20:58:47.295422-03	0	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 20:59:10.722471-03	12000	12400	-400	tolerancia	\N
a6cc7c05-b332-41ef-9150-281d9533195f	2026-11-26	3e48deac-9672-4089-8718-47eedb8b61fb	2026-11-26 21:10:08.156153-03	0	\N	\N	\N	\N	\N	\N	\N
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: nakama
--

COPY public.users (id, name, username, role, password_hash, pin_hash, active, created_at) FROM stdin;
dfd21166-4e71-4f61-9129-395e69f772d8	Fede	fede	cocina	\N	$argon2id$v=19$m=19456,t=2,p=1$ab1Ehy5OAcbV+r51RhQSOQ$uN7soTmpdBkihUP57LiX+vvkNeE+kCtBKitm3ehIOko	t	2026-10-21 19:28:12.173249-03
3e48deac-9672-4089-8718-47eedb8b61fb	Erick	erick	admin	$argon2id$v=19$m=19456,t=2,p=1$kjXvXWdVcHfQw93vEMXAvw$Luf7GJ5HMBUJVDWq0diVRAg//5Ghtm8TWOFUXUkkRK4	\N	t	2026-10-21 19:28:10.991241-03
\.


--
-- Name: audit_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: nakama
--

SELECT pg_catalog.setval('public.audit_log_id_seq', 166, true);


--
-- Name: order_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: nakama
--

SELECT pg_catalog.setval('public.order_events_id_seq', 35, true);


--
-- Name: order_lines_id_seq; Type: SEQUENCE SET; Schema: public; Owner: nakama
--

SELECT pg_catalog.setval('public.order_lines_id_seq', 12, true);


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
-- Name: recipe_lines recipe_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: nakama
--

ALTER TABLE ONLY public.recipe_lines
    ADD CONSTRAINT recipe_lines_pkey PRIMARY KEY (menu_item_id, ingredient_id);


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

\unrestrict fc3HexF1iu0695F0YurwpZSP0sng7KepvMfsmsbEbB1jqBN0REAJqsDGpnAC3Wd

