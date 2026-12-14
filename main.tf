data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

resource "aws_vpc" "tp" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.project_name}-vpc" }
}

resource "aws_internet_gateway" "tp" {
  vpc_id = aws_vpc.tp.id
  tags   = { Name = "${var.project_name}-igw" }
}

resource "aws_subnet" "public" {
  count                   = 2
  vpc_id                  = aws_vpc.tp.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.project_name}-public-${count.index + 1}" }
}

resource "aws_subnet" "private" {
  count             = 2
  vpc_id            = aws_vpc.tp.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]
  tags              = { Name = "${var.project_name}-private-${count.index + 1}" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.tp.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.tp.id
  }

  tags = { Name = "${var.project_name}-public-rt" }
}

resource "aws_route_table_association" "public" {
  count          = 2
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Table de routage explicite pour les sous-reseaux prives (routage local uniquement, sans NAT Gateway).
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.tp.id

  tags = { Name = "${var.project_name}-private-rt" }
}

resource "aws_route_table_association" "private" {
  count          = 2
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

resource "aws_security_group" "web" {
  name        = "${var.project_name}-web-sg"
  description = "Acces HTTP au serveur et SSH limite a votre adresse IP"
  vpc_id      = aws_vpc.tp.id

  ingress {
    description = "SSH depuis le CIDR fourni"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  dynamic "ingress" {
    for_each = var.enable_load_balancer ? [] : [1]
    content {
      description = "HTTP direct pour la premiere etape"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  dynamic "ingress" {
    for_each = var.enable_load_balancer ? [1] : []
    content {
      description     = "HTTP depuis le load balancer uniquement"
      from_port       = 80
      to_port         = 80
      protocol        = "tcp"
      security_groups = [aws_security_group.alb[0].id]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-web-sg" }
}

resource "aws_instance" "web" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.web.id]
  associate_public_ip_address = true
  key_name                    = var.key_pair_name

  user_data_replace_on_change = true

  user_data = <<-EOF
    #!/bin/bash
    set -uo pipefail
    apt-get update
    apt-get install -y nginx curl
    systemctl enable --now nginx

    # Recupere les infos reelles de l'instance via le service de metadonnees AWS (IMDSv2)
    TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 300" || true)
    md() { curl -sf -H "X-aws-ec2-metadata-token: $TOKEN" "http://169.254.169.254/latest/meta-data/$1" || echo "inconnu"; }
    INSTANCE_ID=$(md instance-id)
    AZ=$(md placement/availability-zone)
    PRIVATE_IP=$(md local-ipv4)
    INSTANCE_TYPE=$(md instance-type)
    BOOT_TIME=$(date -u +%Y-%m-%dT%H:%M:%SZ)

    cat <<'HTML' > /var/www/html/index.nginx-debian.html
    <!DOCTYPE html>
    <html lang="fr">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>TP3 Terraform AWS - ${var.project_name}</title>
    <style>
    :root{--bg:#070b16;--card:#0f172acc;--line:#1e293b;--txt:#e2e8f0;--mut:#94a3b8;--a:#38bdf8;--b:#a78bfa;--ok:#34d399;--aws:#ff9900}
    *{box-sizing:border-box;margin:0;padding:0}
    body{font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;background:var(--bg);color:var(--txt);min-height:100vh;overflow-x:hidden}
    body:before{content:"";position:fixed;inset:0;background:radial-gradient(circle at 15% 20%,#1d4ed855,transparent 40%),radial-gradient(circle at 85% 70%,#7c3aed44,transparent 40%);z-index:-2}
    body:after{content:"";position:fixed;inset:0;background-image:linear-gradient(#ffffff08 1px,transparent 1px),linear-gradient(90deg,#ffffff08 1px,transparent 1px);background-size:40px 40px;z-index:-1}
    .wrap{max-width:1100px;margin:auto;padding:48px 22px}
    .tag{display:inline-flex;gap:8px;align-items:center;border:1px solid var(--line);background:var(--card);padding:6px 14px;border-radius:99px;font-size:13px;color:var(--mut)}
    .dot{width:8px;height:8px;border-radius:50%;background:var(--ok);box-shadow:0 0 0 0 #34d39988;animation:pulse 1.6s infinite}
    @keyframes pulse{70% {box-shadow:0 0 0 10px #34d39900}100% {box-shadow:0 0 0 0 #34d39900}}
    h1{font-size:clamp(34px,6vw,64px);line-height:1.05;margin:22px 0 14px;letter-spacing:-1.5px}
    .grad{background:linear-gradient(90deg,var(--a),var(--b));-webkit-background-clip:text;background-clip:text;color:transparent}
    .lead{font-size:clamp(16px,2vw,20px);color:var(--mut);max-width:720px}
    .lead b{color:var(--txt)}
    .term{margin:34px 0;background:#020617;border:1px solid var(--line);border-radius:14px;overflow:hidden;box-shadow:0 30px 60px #0008}
    .bar{display:flex;gap:7px;padding:12px 14px;border-bottom:1px solid var(--line)}
    .bar i{width:12px;height:12px;border-radius:50%;background:#ef4444}.bar i:nth-child(2){background:#f59e0b}.bar i:nth-child(3){background:#22c55e}
    pre{font-family:ui-monospace,Consolas,monospace;font-size:14px;padding:18px;min-height:190px;white-space:pre-wrap;color:#cbd5e1}
    .p{color:var(--ok)}.g{color:var(--ok)}.y{color:#fbbf24}.c{color:var(--a)}
    .cur{display:inline-block;width:8px;height:16px;background:var(--a);vertical-align:middle;animation:blink 1s steps(1) infinite}
    @keyframes blink{50% {opacity:0}}
    h2{font-size:26px;margin:54px 0 18px}
    h2 small{display:block;font-size:14px;color:var(--mut);font-weight:400;margin-top:6px}
    .flow{display:flex;align-items:center;gap:0;flex-wrap:wrap;justify-content:center;background:var(--card);border:1px solid var(--line);border-radius:16px;padding:26px 14px}
    .node{text-align:center;padding:14px 16px;border:1px solid var(--line);border-radius:12px;background:#0b1222;min-width:120px}
    .node b{display:block;font-size:15px}.node span{font-size:12px;color:var(--mut)}
    .node.aws{border-color:#ff990066}.node.ec2{border-color:#34d39966}
    .link{position:relative;width:60px;height:2px;background:var(--line);overflow:hidden}
    .link:after{content:"";position:absolute;left:-20px;top:-2px;width:20px;height:6px;border-radius:3px;background:linear-gradient(90deg,transparent,var(--a));animation:pkt 1.4s linear infinite}
    @keyframes pkt{to{left:60px}}
    .grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:14px}
    .card{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:18px;transition:.25s}
    .card:hover{transform:translateY(-4px);border-color:var(--a)}
    .k{font-size:12px;color:var(--mut);text-transform:uppercase;letter-spacing:1px}
    .v{font-family:ui-monospace,Consolas,monospace;font-size:17px;margin-top:6px;color:var(--a);word-break:break-all}
    .team .card{display:flex;align-items:center;gap:14px}
    .av{flex:none;width:52px;height:52px;border-radius:50%;display:grid;place-items:center;font-weight:700;color:#0b1222;background:linear-gradient(135deg,var(--a),var(--b))}
    .team .n{font-weight:600;font-size:15px;line-height:1.3}
    .steps{display:flex;flex-wrap:wrap;gap:10px}
    .steps span{font-family:ui-monospace,Consolas,monospace;padding:10px 16px;border-radius:10px;border:1px solid var(--line);background:var(--card)}
    .steps span:nth-child(1){color:var(--a)}.steps span:nth-child(2){color:#fbbf24}.steps span:nth-child(3){color:var(--ok)}.steps span:nth-child(4){color:#f87171}
    footer{margin-top:60px;padding-top:24px;border-top:1px solid var(--line);color:var(--mut);font-size:14px;display:flex;justify-content:space-between;flex-wrap:wrap;gap:10px}
    .fade{opacity:0;transform:translateY(16px);animation:in .8s forwards}
    @keyframes in{to{opacity:1;transform:none}}
    </style>
    </head>
    <body>
    <div class="wrap">
      <span class="tag fade"><span class="dot"></span> En ligne depuis <b id="up">...</b> &middot; AWS eu-north-1 (Stockholm)</span>

      <h1 class="fade" style="animation-delay:.1s">Ce serveur n'existait pas<br><span class="grad">il y a quelques minutes.</span></h1>
      <p class="lead fade" style="animation-delay:.2s">Aucun clic dans une console. Un reseau entier, un pare-feu, un serveur et un load balancer ont ete <b>decrits en code</b> puis crees par <b>une seule commande</b>. C'est ca, l'<b>Infrastructure as Code</b>.</p>

      <div class="term fade" style="animation-delay:.3s">
        <div class="bar"><i></i><i></i><i></i></div>
        <pre id="t"></pre>
      </div>

      <h2>Le chemin de votre requete<small>Chaque point lumineux represente une requete HTTP qui traverse notre infrastructure.</small></h2>
      <div class="flow">
        <div class="node"><b>Vous</b><span>navigateur</span></div><div class="link"></div>
        <div class="node aws"><b>Internet Gateway</b><span>porte du VPC</span></div><div class="link"></div>
        <div class="node aws"><b>Load Balancer</b><span>2 sous-reseaux publics</span></div><div class="link"></div>
        <div class="node aws"><b>Security Group</b><span>pare-feu</span></div><div class="link"></div>
        <div class="node ec2"><b>EC2 Ubuntu</b><span>Nginx</span></div>
      </div>

      <h2>Vous etes servi en ce moment par<small>Valeurs lues en direct aupres d'AWS au demarrage du serveur.</small></h2>
      <div class="grid">
        <div class="card"><div class="k">Instance</div><div class="v">__INSTANCE_ID__</div></div>
        <div class="card"><div class="k">Zone de disponibilite</div><div class="v">__AZ__</div></div>
        <div class="card"><div class="k">IP privee (VPC 10.0.0.0/16)</div><div class="v">__PRIVATE_IP__</div></div>
        <div class="card"><div class="k">Type</div><div class="v">__INSTANCE_TYPE__</div></div>
      </div>

      <h2>Le cycle de vie complet</h2>
      <div class="steps"><span>terraform init</span><span>terraform plan</span><span>terraform apply</span><span>terraform destroy</span></div>

      <h2>L'equipe derriere l'infrastructure<small>Groupe 3 &middot; ITT3-IR &middot; Cloud Computing</small></h2>
      <div class="grid team">
        <div class="card"><div class="av">EM</div><div class="n">EVINA MBAHO ERIC</div></div>
        <div class="card"><div class="av">NO</div><div class="n">NGUEGNI ONGOLO ANTOINE DEPADOUX</div></div>
        <div class="card"><div class="av">FS</div><div class="n">FADIMATOU SAIDOU</div></div>
        <div class="card"><div class="av">AA</div><div class="n">ABBO ALKAMILA SALAMATOU</div></div>
        <div class="card"><div class="av">NT</div><div class="n">NKOUMOU TJADE GRINNEL GERMAIN</div></div>
      </div>

      <footer><span>SUP'PTIC &middot; TP3 Infrastructure as Code avec Terraform</span><span>Projet : ${var.project_name}</span></footer>
    </div>
    <script>
    var boot = new Date("__BOOT_TIME__");
    function up(){var s=Math.max(0,Math.floor((Date.now()-boot)/1000));var h=Math.floor(s/3600),m=Math.floor(s%3600/60),x=s%60;
      document.getElementById("up").textContent=(h?h+" h ":"")+m+" min "+(x<10?"0":"")+x+" s";}
    if(!isNaN(boot)){up();setInterval(up,1000);}else{document.getElementById("up").textContent="peu";}
    var L=[["p","$ terraform apply"],["","Plan: 18 to add, 0 to change, 0 to destroy."],["y","Do you want to perform these actions? yes"],
      ["c","aws_vpc.tp: Creation complete"],["c","aws_subnet.public[0..1]: Creation complete"],["c","aws_security_group.web: Creation complete"],
      ["c","aws_instance.web: Creation complete"],["c","aws_lb.web[0]: Creation complete"],["g","Apply complete! Resources: 18 added. Vous lisez le resultat."]];
    var t=document.getElementById("t"),i=0,j=0;
    function type(){if(i>=L.length){t.insertAdjacentHTML("beforeend",'<span class="cur"></span>');return;}
      var line=L[i];if(j===0){var sp=document.createElement("span");sp.className=line[0];t.appendChild(sp);}
      var sp2=t.lastChild;if(j<line[1].length){sp2.textContent+=line[1][j++];setTimeout(type,i===0?60:12);}
      else{t.appendChild(document.createTextNode("\n"));i++;j=0;setTimeout(type,i===1?500:250);}}
    type();
    </script>
    </body>
    </html>
    HTML

    F=/var/www/html/index.nginx-debian.html
    sed -i -e "s|__INSTANCE_ID__|$INSTANCE_ID|g" -e "s|__AZ__|$AZ|g" -e "s|__PRIVATE_IP__|$PRIVATE_IP|g" \
           -e "s|__INSTANCE_TYPE__|$INSTANCE_TYPE|g" -e "s|__BOOT_TIME__|$BOOT_TIME|g" "$F"
  EOF

  tags = { Name = "${var.project_name}-web" }
}

resource "aws_security_group" "alb" {
  count       = var.enable_load_balancer ? 1 : 0
  name        = "${var.project_name}-alb-sg"
  description = "HTTP public vers le load balancer"
  vpc_id      = aws_vpc.tp.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-alb-sg" }
}

resource "aws_lb" "web" {
  count              = var.enable_load_balancer ? 1 : 0
  name               = "${var.project_name}-alb"
  internal           = false
  load_balancer_type = "application"
  subnets            = aws_subnet.public[*].id
  security_groups    = [aws_security_group.alb[0].id]
  tags               = { Name = "${var.project_name}-alb" }
}

resource "aws_lb_target_group" "web" {
  count    = var.enable_load_balancer ? 1 : 0
  name     = "${var.project_name}-targets"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.tp.id

  health_check {
    path                = "/"
    matcher             = "200-399"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

resource "aws_lb_target_group_attachment" "web" {
  count            = var.enable_load_balancer ? 1 : 0
  target_group_arn = aws_lb_target_group.web[0].arn
  target_id        = aws_instance.web.id
  port             = 80
}

resource "aws_lb_listener" "http" {
  count             = var.enable_load_balancer ? 1 : 0
  load_balancer_arn = aws_lb.web[0].arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web[0].arn
  }
}
