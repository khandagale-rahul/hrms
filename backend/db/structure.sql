SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: countries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.countries (
    code character varying(2) NOT NULL,
    name character varying NOT NULL,
    currency_code character varying(3) NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT countries_code_format CHECK (((code)::text ~ '^[A-Z]{2}$'::text))
);


--
-- Name: employments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.employments (
    id bigint NOT NULL,
    employee_id bigint NOT NULL,
    hired_on date NOT NULL,
    separated_on date,
    separation_category character varying,
    separation_reason text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT employments_separated_on_after_hired_on CHECK ((separated_on >= hired_on)),
    CONSTRAINT employments_separation_category_valid CHECK (((separation_category)::text = ANY ((ARRAY['resigned'::character varying, 'terminated'::character varying, 'retired'::character varying, 'deceased'::character varying, 'absconded'::character varying])::text[]))),
    CONSTRAINT employments_separation_date_and_category_together CHECK (((separated_on IS NULL) = (separation_category IS NULL))),
    CONSTRAINT employments_separation_reason_only_when_separated CHECK (((separation_reason IS NULL) OR (separated_on IS NOT NULL)))
);


--
-- Name: current_employments; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.current_employments AS
 SELECT DISTINCT ON (employee_id) id,
    employee_id,
    hired_on,
    separated_on,
    separation_category,
    separation_reason,
    created_at,
    updated_at
   FROM public.employments
  ORDER BY employee_id, hired_on DESC;


--
-- Name: salaries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.salaries (
    id bigint NOT NULL,
    employee_id bigint NOT NULL,
    amount numeric(14,2) NOT NULL,
    currency character varying(3) NOT NULL,
    effective_on date NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    changed_by_id bigint,
    CONSTRAINT salaries_amount_positive CHECK ((amount > (0)::numeric)),
    CONSTRAINT salaries_currency_format CHECK (((currency)::text ~ '^[A-Z]{3}$'::text))
);


--
-- Name: current_salaries; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.current_salaries AS
 SELECT DISTINCT ON (employee_id) id,
    employee_id,
    amount,
    currency,
    effective_on,
    created_at,
    updated_at
   FROM public.salaries
  ORDER BY employee_id, effective_on DESC;


--
-- Name: departments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.departments (
    id bigint NOT NULL,
    name character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: departments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.departments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: departments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.departments_id_seq OWNED BY public.departments.id;


--
-- Name: employees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.employees (
    id bigint NOT NULL,
    employee_code character varying NOT NULL,
    full_name character varying NOT NULL,
    email character varying NOT NULL,
    country_code character varying(2) NOT NULL,
    department_id bigint NOT NULL,
    job_title_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT employees_employee_code_format CHECK (((employee_code)::text ~ '^EMP-[0-9]{5}$'::text))
);


--
-- Name: employee_code_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.employee_code_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: employee_code_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.employee_code_seq OWNED BY public.employees.employee_code;


--
-- Name: employees_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.employees_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: employees_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.employees_id_seq OWNED BY public.employees.id;


--
-- Name: employments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.employments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: employments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.employments_id_seq OWNED BY public.employments.id;


--
-- Name: exchange_rates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exchange_rates (
    currency_code character varying(3) NOT NULL,
    usd_per_unit numeric(18,8) NOT NULL,
    as_of date NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT exchange_rates_currency_code_format CHECK (((currency_code)::text ~ '^[A-Z]{3}$'::text)),
    CONSTRAINT exchange_rates_usd_is_one CHECK ((((currency_code)::text <> 'USD'::text) OR (usd_per_unit = (1)::numeric))),
    CONSTRAINT exchange_rates_usd_per_unit_positive CHECK ((usd_per_unit > (0)::numeric))
);


--
-- Name: job_titles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.job_titles (
    id bigint NOT NULL,
    name character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: job_titles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.job_titles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: job_titles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.job_titles_id_seq OWNED BY public.job_titles.id;


--
-- Name: salaries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.salaries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: salaries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.salaries_id_seq OWNED BY public.salaries.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessions (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    ip_address character varying,
    user_agent character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: sessions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sessions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sessions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sessions_id_seq OWNED BY public.sessions.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    employee_id bigint NOT NULL,
    password_digest character varying NOT NULL,
    role character varying DEFAULT 'employee'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT users_role_valid CHECK (((role)::text = ANY ((ARRAY['hr_manager'::character varying, 'employee'::character varying])::text[])))
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: departments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.departments ALTER COLUMN id SET DEFAULT nextval('public.departments_id_seq'::regclass);


--
-- Name: employees id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employees ALTER COLUMN id SET DEFAULT nextval('public.employees_id_seq'::regclass);


--
-- Name: employees employee_code; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employees ALTER COLUMN employee_code SET DEFAULT ('EMP-'::text || lpad((nextval('public.employee_code_seq'::regclass))::text, 5, '0'::text));


--
-- Name: employments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employments ALTER COLUMN id SET DEFAULT nextval('public.employments_id_seq'::regclass);


--
-- Name: job_titles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_titles ALTER COLUMN id SET DEFAULT nextval('public.job_titles_id_seq'::regclass);


--
-- Name: salaries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.salaries ALTER COLUMN id SET DEFAULT nextval('public.salaries_id_seq'::regclass);


--
-- Name: sessions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions ALTER COLUMN id SET DEFAULT nextval('public.sessions_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: countries countries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.countries
    ADD CONSTRAINT countries_pkey PRIMARY KEY (code);


--
-- Name: departments departments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (id);


--
-- Name: employees employees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT employees_pkey PRIMARY KEY (id);


--
-- Name: employments employments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employments
    ADD CONSTRAINT employments_pkey PRIMARY KEY (id);


--
-- Name: exchange_rates exchange_rates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exchange_rates
    ADD CONSTRAINT exchange_rates_pkey PRIMARY KEY (currency_code);


--
-- Name: job_titles job_titles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_titles
    ADD CONSTRAINT job_titles_pkey PRIMARY KEY (id);


--
-- Name: salaries salaries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.salaries
    ADD CONSTRAINT salaries_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: index_countries_on_currency_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_countries_on_currency_code ON public.countries USING btree (currency_code);


--
-- Name: index_countries_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_countries_on_lower_name ON public.countries USING btree (lower((name)::text));


--
-- Name: index_departments_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_departments_on_lower_name ON public.departments USING btree (lower((name)::text));


--
-- Name: index_employees_on_country_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_employees_on_country_code ON public.employees USING btree (country_code);


--
-- Name: index_employees_on_department_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_employees_on_department_id ON public.employees USING btree (department_id);


--
-- Name: index_employees_on_employee_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_employees_on_employee_code ON public.employees USING btree (employee_code);


--
-- Name: index_employees_on_full_name_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_employees_on_full_name_and_id ON public.employees USING btree (full_name, id);


--
-- Name: index_employees_on_full_name_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_employees_on_full_name_trgm ON public.employees USING gin (full_name public.gin_trgm_ops);


--
-- Name: index_employees_on_job_title_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_employees_on_job_title_id ON public.employees USING btree (job_title_id);


--
-- Name: index_employees_on_lower_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_employees_on_lower_email ON public.employees USING btree (lower((email)::text));


--
-- Name: index_employments_on_employee_id_and_hired_on; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_employments_on_employee_id_and_hired_on ON public.employments USING btree (employee_id, hired_on);


--
-- Name: index_employments_one_open_per_employee; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_employments_one_open_per_employee ON public.employments USING btree (employee_id) WHERE (separated_on IS NULL);


--
-- Name: index_job_titles_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_job_titles_on_lower_name ON public.job_titles USING btree (lower((name)::text));


--
-- Name: index_salaries_on_changed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_salaries_on_changed_by_id ON public.salaries USING btree (changed_by_id);


--
-- Name: index_salaries_on_currency; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_salaries_on_currency ON public.salaries USING btree (currency);


--
-- Name: index_salaries_on_employee_id_and_effective_on; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_salaries_on_employee_id_and_effective_on ON public.salaries USING btree (employee_id, effective_on);


--
-- Name: index_sessions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sessions_on_user_id ON public.sessions USING btree (user_id);


--
-- Name: index_users_on_employee_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_employee_id ON public.users USING btree (employee_id);


--
-- Name: employees fk_rails_0025f65a97; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT fk_rails_0025f65a97 FOREIGN KEY (department_id) REFERENCES public.departments(id);


--
-- Name: employments fk_rails_2a715e227c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employments
    ADD CONSTRAINT fk_rails_2a715e227c FOREIGN KEY (employee_id) REFERENCES public.employees(id);


--
-- Name: salaries fk_rails_355200410d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.salaries
    ADD CONSTRAINT fk_rails_355200410d FOREIGN KEY (changed_by_id) REFERENCES public.users(id);


--
-- Name: salaries fk_rails_4c1987b876; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.salaries
    ADD CONSTRAINT fk_rails_4c1987b876 FOREIGN KEY (employee_id) REFERENCES public.employees(id);


--
-- Name: sessions fk_rails_758836b4f0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_rails_758836b4f0 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: countries fk_rails_7f4c64318d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.countries
    ADD CONSTRAINT fk_rails_7f4c64318d FOREIGN KEY (currency_code) REFERENCES public.exchange_rates(currency_code);


--
-- Name: employees fk_rails_95427cb122; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT fk_rails_95427cb122 FOREIGN KEY (job_title_id) REFERENCES public.job_titles(id);


--
-- Name: employees fk_rails_a0cc37789e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT fk_rails_a0cc37789e FOREIGN KEY (country_code) REFERENCES public.countries(code);


--
-- Name: users fk_rails_bb0d626f7d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT fk_rails_bb0d626f7d FOREIGN KEY (employee_id) REFERENCES public.employees(id);


--
-- Name: salaries fk_rails_c14c4b8323; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.salaries
    ADD CONSTRAINT fk_rails_c14c4b8323 FOREIGN KEY (currency) REFERENCES public.exchange_rates(currency_code);


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261203210004'),
('20261203210003'),
('20261203210002'),
('20261203210001'),
('20261203210000'),
('20261203200000'),
('20261203190000'),
('20261203180000'),
('20261203170000'),
('20261203160000'),
('20261203150000'),
('20261203140000'),
('20261203130000'),
('20261203114433');

