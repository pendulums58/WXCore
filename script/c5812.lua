-- WXDi-P14-039 グズ子～サドネス～
-- 【出】：シグニのカード名１つを宣言する。あなたのデッキの上から宣言したカードがめくれるまで公開する。そのシグニを場に出し、残りをトラッシュに置く。この方法で場に出たシグニの【出】能力は発動しない。
-- 【出】《黒》《無》《無》：あなたのトラッシュからシグニ１枚を対象とし、それを場に出す。それの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  -- 낼 수 없으면 그 카드도 트래시에(FAQ 2). 끝까지 없으면 모두 트래시(FAQ 3). 레벨 제한은 지킨다(FAQ 4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local cid=Duel.AnnounceCard(tp)
    local n,g,hit=0,nil,nil
    repeat
      n=n+1
      g=Duel.GetDecktopGroup(tp,n)
      hit=g:Filter(function(x) return x:IsSigni() and x:IsCardName(cid) end,nil):GetFirst()
    until hit or g:GetCount()<n
    if g:GetCount()==0 then return end
    Duel.RevealCards(g)
    if hit then Duel.PutOnField(hit,tp,true) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToTrash(rest,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{B}{C}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp,true) end
  end)
  c:RegisterEffect(e2)
end
